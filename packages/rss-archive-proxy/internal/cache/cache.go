package cache

import (
	"encoding/json"
	"os"
	"sort"
	"sync"
	"time"
)

type Entry struct {
	ArchivedURL string    `json:"archived_url"`
	Title       string    `json:"title,omitempty"`
	Description string    `json:"description,omitempty"`
	Author      string    `json:"author,omitempty"`
	GUID        string    `json:"guid,omitempty"`
	Published   time.Time `json:"published,omitempty"`
	CachedAt    time.Time `json:"cached_at"`
}

type Cache struct {
	mu      sync.RWMutex
	path    string
	entries map[string]Entry // original URL -> Entry
}

func New(path string) (*Cache, error) {
	c := &Cache{
		path:    path,
		entries: make(map[string]Entry),
	}

	if err := c.load(); err != nil && !os.IsNotExist(err) {
		return nil, err
	}

	return c, nil
}

func (c *Cache) Get(originalURL string) (Entry, bool) {
	c.mu.RLock()
	defer c.mu.RUnlock()

	entry, ok := c.entries[originalURL]
	return entry, ok
}

func (c *Cache) Set(originalURL string, entry Entry) error {
	c.mu.Lock()
	defer c.mu.Unlock()

	entry.CachedAt = time.Now()
	c.entries[originalURL] = entry

	return c.save()
}

// GUIDs returns a snapshot of nonempty identifiers for the next poll.
func (c *Cache) GUIDs() map[string]bool {
	c.mu.RLock()
	defer c.mu.RUnlock()

	seen := make(map[string]bool)
	for _, entry := range c.entries {
		if entry.GUID != "" {
			seen[entry.GUID] = true
		}
	}
	return seen
}

// AllEntries returns all cached entries, newest publication and cache time first.
func (c *Cache) AllEntries() []Entry {
	c.mu.RLock()
	defer c.mu.RUnlock()

	urls := make([]string, 0, len(c.entries))
	for url := range c.entries {
		urls = append(urls, url)
	}

	sort.Slice(urls, func(i, j int) bool {
		a, b := c.entries[urls[i]], c.entries[urls[j]]
		if !a.Published.Equal(b.Published) {
			return a.Published.After(b.Published)
		}
		if !a.CachedAt.Equal(b.CachedAt) {
			return a.CachedAt.After(b.CachedAt)
		}
		return urls[i] < urls[j]
	})

	entries := make([]Entry, 0, len(urls))
	for _, url := range urls {
		entries = append(entries, c.entries[url])
	}
	return entries
}

func (c *Cache) load() error {
	data, err := os.ReadFile(c.path)
	if err != nil {
		return err
	}

	return json.Unmarshal(data, &c.entries)
}

func (c *Cache) save() error {
	data, err := json.MarshalIndent(c.entries, "", "  ")
	if err != nil {
		return err
	}

	return os.WriteFile(c.path, data, 0644)
}
