package feed

import (
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"slices"
	"testing"
	"time"

	"github.com/minmaximilian/rss-archive-proxy/internal/cache"
	"github.com/minmaximilian/rss-archive-proxy/internal/config"
)

func loadCache(t *testing.T, entries map[string]cache.Entry) *cache.Cache {
	t.Helper()
	path := filepath.Join(t.TempDir(), "cache.json")
	data, err := json.Marshal(entries)
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(path, data, 0600); err != nil {
		t.Fatal(err)
	}
	c, err := cache.New(path)
	if err != nil {
		t.Fatal(err)
	}
	return c
}

type recorder struct{ links []string }

func (r *recorder) Archive(link string) (string, error) {
	r.links = append(r.links, link)
	return "", errors.New("simulate failed submission")
}

func TestPollSkipsCachedAndRepeatedGUIDs(t *testing.T) {
	c := loadCache(t, map[string]cache.Entry{
		"https://example.org/a?ref=old": {GUID: "cached", ArchivedURL: "https://archive.org/a"},
	})
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprint(w, `<rss version="2.0"><channel><title>News</title>
			<item><title>Same</title><link>https://example.org/a?ref=new</link><guid>cached</guid></item>
			<item><title>Same</title><link>https://example.org/b?ref=1</link><guid>new</guid></item>
			<item><title>Same</title><link>https://example.org/b?ref=2</link><guid>new</guid></item>
			<item><title>Same</title><link>https://example.org/c</link></item>
			<item><title>Same</title><link>https://example.org/d</link></item>
		</channel></rss>`)
	}))
	defer server.Close()
	r := &recorder{}
	p := NewProxy(config.FeedConfig{SourceURL: server.URL}, r, c)
	want := []string{"https://example.org/b?ref=1", "https://example.org/c", "https://example.org/d"}
	for range 2 { // Failed submissions are eligible again on the next poll.
		r.links = nil
		if err := p.Poll(t.Context()); err != nil {
			t.Fatal(err)
		}
		if !slices.Equal(r.links, want) {
			t.Fatalf("submitted %v, want %v", r.links, want)
		}
	}
}

func TestRebuildDeduplicatesBeforeLimit(t *testing.T) {
	newest := time.Unix(1700000000, 0)
	entries := map[string]cache.Entry{
		"a": {GUID: "story", Published: newest, CachedAt: newest, ArchivedURL: "https://archive.org/winner"},
		"b": {GUID: "story", Published: newest, CachedAt: newest, ArchivedURL: "https://archive.org/tied"},
		"c": {GUID: "story", Published: newest, ArchivedURL: "https://archive.org/earlier"},
		"d": {GUID: "story", Published: newest.Add(-time.Hour), ArchivedURL: "https://archive.org/old"},
	}
	for i := 1; i <= maxFeedItems; i++ {
		link := fmt.Sprintf("https://archive.org/%d", i)
		entries[link] = cache.Entry{Title: "Same", ArchivedURL: link, Published: newest.Add(-time.Duration(i) * time.Second)}
	}
	c := loadCache(t, entries)
	p := NewProxy(config.FeedConfig{SourceURL: "https://example.org"}, nil, c)
	p.rebuildFeed("News", "History")
	out, err := p.parser.ParseString(p.RSS())
	if err != nil {
		t.Fatal(err)
	}
	if len(out.Items) != maxFeedItems {
		t.Fatalf("got %d items, want %d", len(out.Items), maxFeedItems)
	}
	for i, item := range out.Items {
		want := fmt.Sprintf("https://archive.org/%d", i)
		if i == 0 {
			want = entries["a"].ArchivedURL
		}
		if item.Link != want {
			t.Fatalf("item %d: got %q, want %q", i, item.Link, want)
		}
	}
	if len(c.AllEntries()) != len(entries) {
		t.Fatal("lost cache history")
	}
}
