package feed

import (
	"context"
	"errors"
	"fmt"
	"log"
	"sync"
	"time"

	"github.com/gorilla/feeds"
	"github.com/minmaximilian/rss-archive-proxy/internal/archive"
	"github.com/minmaximilian/rss-archive-proxy/internal/cache"
	"github.com/minmaximilian/rss-archive-proxy/internal/config"
	"github.com/mmcdole/gofeed"
)

const maxFeedItems = 200

// Proxy manages a single feed: polls the source, archives links, serves the result.
type Proxy struct {
	cfg      config.FeedConfig
	strategy archive.Strategy
	cache    *cache.Cache
	parser   *gofeed.Parser

	mu       sync.RWMutex
	rssOut   string // cached RSS XML output
	lastPoll time.Time
}

func NewProxy(cfg config.FeedConfig, strategy archive.Strategy, c *cache.Cache) *Proxy {
	return &Proxy{
		cfg:      cfg,
		strategy: strategy,
		cache:    c,
		parser:   gofeed.NewParser(),
	}
}

// Poll fetches the source feed, archives each link, then rebuilds the output
// RSS from the full cache history (not just current source items).
func (p *Proxy) Poll(ctx context.Context) error {
	log.Printf("[%s] polling source feed: %s", p.cfg.Name, p.cfg.SourceURL)

	parsedFeed, err := p.parser.ParseURLWithContext(p.cfg.SourceURL, ctx)
	if err != nil {
		return fmt.Errorf("parsing source feed: %w", err)
	}

	// Archive new items from the source feed
	seen := p.cache.GUIDs()
	rateLimited := false
	newItems := 0
	for _, item := range parsedFeed.Items {
		if item.Link == "" || seen[item.GUID] {
			continue
		}

		if _, ok := p.cache.Get(item.Link); ok {
			continue // already archived
		}

		if item.GUID != "" {
			seen[item.GUID] = true
		}
		archivedURL := p.archiveLink(item, &rateLimited)
		if archivedURL != "" {
			newItems++
		}
	}

	// Rebuild output feed from full cache history
	p.rebuildFeed(parsedFeed.Title, parsedFeed.Description)

	log.Printf("[%s] poll complete, %d new items archived", p.cfg.Name, newItems)
	return nil
}

// rebuildFeed generates the RSS output from all cached entries.
func (p *Proxy) rebuildFeed(sourceTitle, sourceDescription string) {
	entries := p.cache.AllEntries()

	outFeed := &feeds.Feed{
		Title:       fmt.Sprintf("%s (archived)", sourceTitle),
		Link:        &feeds.Link{Href: p.cfg.SourceURL},
		Description: sourceDescription,
		Updated:     time.Now(),
	}

	seen := make(map[string]bool)
	for _, entry := range entries {
		if len(outFeed.Items) >= maxFeedItems {
			break
		}
		if entry.GUID != "" {
			if seen[entry.GUID] {
				continue
			}
			seen[entry.GUID] = true
		}

		outItem := &feeds.Item{
			Title:       entry.Title,
			Link:        &feeds.Link{Href: entry.ArchivedURL},
			Description: entry.Description,
			Id:          entry.GUID,
			Created:     entry.Published,
		}

		if entry.Author != "" {
			outItem.Author = &feeds.Author{Name: entry.Author}
		}

		outFeed.Items = append(outFeed.Items, outItem)
	}

	rss, err := outFeed.ToRss()
	if err != nil {
		log.Printf("[%s] error generating RSS: %v", p.cfg.Name, err)
		return
	}

	p.mu.Lock()
	p.rssOut = rss
	p.lastPoll = time.Now()
	p.mu.Unlock()
}

// archiveLink archives a single item, storing metadata in the cache.
func (p *Proxy) archiveLink(item *gofeed.Item, rateLimited *bool) string {
	if *rateLimited {
		return ""
	}

	archivedURL, err := p.strategy.Archive(item.Link)
	if err != nil {
		if errors.Is(err, archive.ErrRateLimited) {
			*rateLimited = true
			log.Printf("[%s] rate limited — skipping remaining unarchived items this poll", p.cfg.Name)
		} else {
			log.Printf("[%s] failed to archive %s: %v", p.cfg.Name, item.Link, err)
		}
		return ""
	}

	published := time.Now()
	if item.PublishedParsed != nil {
		published = *item.PublishedParsed
	} else if item.UpdatedParsed != nil {
		published = *item.UpdatedParsed
	}

	author := ""
	if item.Author != nil {
		author = item.Author.Name
	}

	entry := cache.Entry{
		ArchivedURL: archivedURL,
		Title:       item.Title,
		Description: item.Description,
		Author:      author,
		GUID:        item.GUID,
		Published:   published,
	}

	if err := p.cache.Set(item.Link, entry); err != nil {
		log.Printf("[%s] warning: failed to persist cache: %v", p.cfg.Name, err)
	}

	log.Printf("[%s] archived: %s -> %s", p.cfg.Name, item.Link, archivedURL)

	// Be respectful between successful submissions
	time.Sleep(5 * time.Second)

	return archivedURL
}

// RSS returns the current RSS XML output.
func (p *Proxy) RSS() string {
	p.mu.RLock()
	defer p.mu.RUnlock()
	return p.rssOut
}

// Name returns the feed name.
func (p *Proxy) Name() string {
	return p.cfg.Name
}
