package main

import (
	"context"
	"flag"
	"fmt"
	"log"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"syscall"
	"time"

	"github.com/minmaximilian/rss-archive-proxy/internal/archive"
	"github.com/minmaximilian/rss-archive-proxy/internal/cache"
	"github.com/minmaximilian/rss-archive-proxy/internal/config"
	"github.com/minmaximilian/rss-archive-proxy/internal/feed"
)

func main() {
	configPath := flag.String("config", "config.yaml", "path to config file")
	flag.Parse()

	cfg, err := config.Load(*configPath)
	if err != nil {
		log.Fatalf("failed to load config: %v", err)
	}

	urlCache, err := cache.New(cfg.CachePath)
	if err != nil {
		log.Fatalf("failed to initialize cache: %v", err)
	}

	proxies := make(map[string]*feed.Proxy)
	for _, feedCfg := range cfg.Feeds {
		var strategy archive.Strategy
		switch feedCfg.Strategy {
		case "archive.ph":
			strategy = archive.NewArchivePh()
		default:
			log.Fatalf("unknown strategy %q for feed %q", feedCfg.Strategy, feedCfg.Name)
		}

		slug := slugify(feedCfg.Name)
		proxies[slug] = feed.NewProxy(feedCfg, strategy, urlCache)
	}

	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	// Start periodic polling (includes initial poll with DNS retry)
	go func() {
		// Initial poll with retry for DNS readiness at boot
		for slug, proxy := range proxies {
			log.Printf("initial poll for feed %q (slug: %s)", proxy.Name(), slug)
			for attempt := 1; attempt <= 12; attempt++ {
				if err := proxy.Poll(ctx); err != nil {
					log.Printf("warning: initial poll failed for %q (attempt %d/12): %v", proxy.Name(), attempt, err)
					time.Sleep(10 * time.Second)
					continue
				}
				break
			}
		}

		ticker := time.NewTicker(time.Duration(cfg.PollInterval) * time.Minute)
		defer ticker.Stop()

		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				for _, proxy := range proxies {
					if err := proxy.Poll(ctx); err != nil {
						log.Printf("poll failed for %q: %v", proxy.Name(), err)
					}
				}
			}
		}
	}()

	// HTTP server
	mux := http.NewServeMux()

	// Index page listing all feeds
	mux.HandleFunc("/", func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/" {
			http.NotFound(w, r)
			return
		}

		w.Header().Set("Content-Type", "text/html; charset=utf-8")
		fmt.Fprintf(w, "<h1>rss-archive-proxy</h1><ul>")
		for slug, proxy := range proxies {
			fmt.Fprintf(w, `<li><a href="/feed/%s">%s</a></li>`, slug, proxy.Name())
		}
		fmt.Fprintf(w, "</ul>")
	})

	// Feed endpoints
	for slug, proxy := range proxies {
		p := proxy // capture for closure
		mux.HandleFunc("/feed/"+slug, func(w http.ResponseWriter, r *http.Request) {
			rss := p.RSS()
			if rss == "" {
				http.Error(w, "feed not yet available, try again later", http.StatusServiceUnavailable)
				return
			}
			w.Header().Set("Content-Type", "application/rss+xml; charset=utf-8")
			fmt.Fprint(w, rss)
		})
	}

	addr := fmt.Sprintf("%s:%d", cfg.Server.Host, cfg.Server.Port)
	srv := &http.Server{
		Addr:    addr,
		Handler: mux,
	}

	go func() {
		sigCh := make(chan os.Signal, 1)
		signal.Notify(sigCh, syscall.SIGINT, syscall.SIGTERM)
		<-sigCh

		log.Println("shutting down...")
		cancel()

		shutdownCtx, shutdownCancel := context.WithTimeout(context.Background(), 5*time.Second)
		defer shutdownCancel()
		srv.Shutdown(shutdownCtx)
	}()

	log.Printf("starting server on %s", addr)
	if err := srv.ListenAndServe(); err != http.ErrServerClosed {
		log.Fatalf("server error: %v", err)
	}
}

func slugify(name string) string {
	s := strings.ToLower(name)
	s = strings.ReplaceAll(s, " ", "-")
	// Remove anything that's not alphanumeric or hyphen
	var result strings.Builder
	for _, r := range s {
		if (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '-' {
			result.WriteRune(r)
		}
	}
	return result.String()
}
