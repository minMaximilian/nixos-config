package config

import (
	"fmt"
	"os"

	"gopkg.in/yaml.v3"
)

type ServerConfig struct {
	Port int    `yaml:"port"`
	Host string `yaml:"host"`
}

type FeedConfig struct {
	Name      string `yaml:"name"`
	SourceURL string `yaml:"source_url"`
	Strategy  string `yaml:"strategy"`
}

type Config struct {
	Server       ServerConfig `yaml:"server"`
	PollInterval int          `yaml:"poll_interval"`
	CachePath    string       `yaml:"cache_path"`
	Feeds        []FeedConfig `yaml:"feeds"`
}

func Load(path string) (*Config, error) {
	data, err := os.ReadFile(path)
	if err != nil {
		return nil, fmt.Errorf("reading config file: %w", err)
	}

	cfg := &Config{
		Server: ServerConfig{
			Port: 8090,
			Host: "127.0.0.1",
		},
		PollInterval: 30,
		CachePath:    "cache.json",
	}

	if err := yaml.Unmarshal(data, cfg); err != nil {
		return nil, fmt.Errorf("parsing config file: %w", err)
	}

	if len(cfg.Feeds) == 0 {
		return nil, fmt.Errorf("no feeds configured")
	}

	for i, f := range cfg.Feeds {
		if f.SourceURL == "" {
			return nil, fmt.Errorf("feed %d (%s): source_url is required", i, f.Name)
		}
		if f.Strategy == "" {
			cfg.Feeds[i].Strategy = "archive.ph"
		}
	}

	return cfg, nil
}
