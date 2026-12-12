package archive

import (
	"errors"
	"fmt"
	"io"
	"log"
	"net/url"
	"regexp"
	"strings"
	"sync"
	"time"

	http "github.com/bogdanfinn/fhttp"
	tls_client "github.com/bogdanfinn/tls-client"
	"github.com/bogdanfinn/tls-client/profiles"
)

// Matches short-hash archive URLs like archive.ph/mEh51 but not archive.ph/search, /submit, /www, /https etc.
var archiveShortHashRe = regexp.MustCompile(`https://archive\.(?:ph|today|vn|is|li|fo|md)/([a-zA-Z0-9]{4,8})[^a-zA-Z0-9/]`)

var excludedPaths = map[string]bool{
	"search": true, "submit": true, "www": true, "https": true, "http": true,
	"newest": true, "faq": true, "rss": true,
}

// ErrRateLimited is returned when archive.ph responds with 429.
var ErrRateLimited = errors.New("rate limited by archive.ph")

// Strategy defines the interface for URL archiving backends.
type Strategy interface {
	Archive(originalURL string) (archivedURL string, err error)
}

// ArchivePh implements the archive.ph strategy.
type ArchivePh struct {
	lookupClient tls_client.HttpClient
	submitClient tls_client.HttpClient

	mu       sync.Mutex
	backoff  time.Duration
	cooldown time.Time // don't submit before this time
}

const (
	initialBackoff = 10 * time.Second
	maxBackoff     = 10 * time.Minute
)

var archiveDomains = []string{"archive.ph", "archive.today", "archive.vn", "archive.is", "archive.li", "archive.fo", "archive.md"}

func NewArchivePh() *ArchivePh {
	logger := tls_client.NewNoopLogger()

	lookupClient, _ := tls_client.NewHttpClient(logger,
		tls_client.WithTimeoutSeconds(60),
		tls_client.WithClientProfile(profiles.Firefox_132),
		tls_client.WithCookieJar(tls_client.NewCookieJar()),
	)

	submitClient, _ := tls_client.NewHttpClient(logger,
		tls_client.WithTimeoutSeconds(60),
		tls_client.WithClientProfile(profiles.Firefox_132),
		tls_client.WithNotFollowRedirects(),
		tls_client.WithCookieJar(tls_client.NewCookieJar()),
	)

	return &ArchivePh{
		lookupClient: lookupClient,
		submitClient: submitClient,
		backoff:      initialBackoff,
	}
}

// Archive first checks for an existing archive, then submits if none found.
func (a *ArchivePh) Archive(originalURL string) (string, error) {
	a.mu.Lock()
	waitUntil := a.cooldown
	a.mu.Unlock()

	if time.Now().Before(waitUntil) {
		wait := time.Until(waitUntil)
		log.Printf("rate-limit cooldown: waiting %s before next request", wait.Round(time.Second))
		time.Sleep(wait)
	}

	existing, err := a.checkExisting(originalURL)
	if err != nil {
		log.Printf("warning: failed to check existing archive for %s: %v", originalURL, err)
	}
	if existing != "" {
		a.resetBackoff()
		return existing, nil
	}

	result, err := a.submit(originalURL)
	if errors.Is(err, ErrRateLimited) {
		a.increaseBackoff()
		return "", err
	}
	if err == nil {
		a.resetBackoff()
	}
	return result, err
}

func (a *ArchivePh) increaseBackoff() {
	a.mu.Lock()
	defer a.mu.Unlock()

	if a.backoff < initialBackoff {
		a.backoff = initialBackoff
	}
	a.cooldown = time.Now().Add(a.backoff)
	log.Printf("rate limited — backing off for %s", a.backoff.Round(time.Second))
	a.backoff = min(a.backoff*2, maxBackoff)
}

func (a *ArchivePh) resetBackoff() {
	a.mu.Lock()
	defer a.mu.Unlock()
	a.backoff = initialBackoff
}

// checkExisting looks up an existing archived version of a URL.
func (a *ArchivePh) checkExisting(originalURL string) (string, error) {
	checkURL := fmt.Sprintf("https://archive.ph/%s", originalURL)

	req, err := http.NewRequest(http.MethodGet, checkURL, nil)
	if err != nil {
		return "", err
	}
	setBrowserHeaders(req)

	resp, err := a.lookupClient.Do(req)
	if err != nil {
		return "", err
	}
	defer resp.Body.Close()

	if resp.StatusCode == http.StatusTooManyRequests {
		io.Copy(io.Discard, resp.Body)
		return "", fmt.Errorf("%w (status 429 on lookup)", ErrRateLimited)
	}

	if resp.StatusCode != http.StatusOK {
		io.Copy(io.Discard, resp.Body)
		return "", nil
	}

	body, err := io.ReadAll(resp.Body)
	if err != nil {
		return "", err
	}

	// Find the first short-hash archive URL (e.g. archive.ph/mEh51)
	matches := archiveShortHashRe.FindAllSubmatch(body, -1)
	for _, m := range matches {
		hash := string(m[1])
		if !excludedPaths[strings.ToLower(hash)] {
			// Return just the URL part (strip trailing non-alphanumeric char from regex)
			full := string(m[0])
			return full[:len(full)-1], nil
		}
	}

	return "", nil
}

// submit sends a URL to archive.ph for archiving.
func (a *ArchivePh) submit(originalURL string) (string, error) {
	formData := "url=" + url.QueryEscape(originalURL)
	req, err := http.NewRequest(http.MethodPost, "https://archive.ph/submit/",
		strings.NewReader(formData))
	if err != nil {
		return "", fmt.Errorf("creating submit request: %w", err)
	}

	setBrowserHeaders(req)
	req.Header.Set("Content-Type", "application/x-www-form-urlencoded")

	resp, err := a.submitClient.Do(req)
	if err != nil {
		return "", fmt.Errorf("submitting to archive.ph: %w", err)
	}
	defer resp.Body.Close()

	if loc := resp.Header.Get("Location"); loc != "" {
		return loc, nil
	}

	if refresh := resp.Header.Get("Refresh"); refresh != "" {
		parts := strings.SplitN(refresh, "url=", 2)
		if len(parts) == 2 {
			return strings.TrimSpace(parts[1]), nil
		}
	}

	if resp.StatusCode == http.StatusTooManyRequests {
		return "", fmt.Errorf("%w (status 429)", ErrRateLimited)
	}

	body, _ := io.ReadAll(resp.Body)
	return "", fmt.Errorf("unexpected response from archive.ph (status %d): %s", resp.StatusCode, string(body[:min(len(body), 500)]))
}

func setBrowserHeaders(req *http.Request) {
	req.Header = http.Header{
		"User-Agent":                {"Mozilla/5.0 (X11; Linux x86_64; rv:128.0) Gecko/20100101 Firefox/128.0"},
		"Accept":                    {"text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8"},
		"Accept-Language":           {"en-US,en;q=0.5"},
		"Accept-Encoding":           {"gzip, deflate, br"},
		"DNT":                       {"1"},
		"Upgrade-Insecure-Requests": {"1"},
		"Sec-Fetch-Dest":            {"document"},
		"Sec-Fetch-Mode":            {"navigate"},
		"Sec-Fetch-Site":            {"none"},
		"Sec-Fetch-User":            {"?1"},
		http.HeaderOrderKey: {
			"user-agent",
			"accept",
			"accept-language",
			"accept-encoding",
			"dnt",
			"upgrade-insecure-requests",
			"sec-fetch-dest",
			"sec-fetch-mode",
			"sec-fetch-site",
			"sec-fetch-user",
		},
	}
}
