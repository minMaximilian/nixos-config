package archive

import (
	"io"
	"strings"
	"testing"

	http "github.com/bogdanfinn/fhttp"
	tls_client "github.com/bogdanfinn/tls-client"
)

type formReceiver struct {
	tls_client.HttpClient
	wantURL string
}

func (receiver formReceiver) Do(req *http.Request) (*http.Response, error) {
	if err := req.ParseForm(); err != nil {
		return nil, err
	}
	if req.PostForm.Get("url") != receiver.wantURL {
		return &http.Response{
			StatusCode: http.StatusOK,
			Header:     make(http.Header),
			Body:       io.NopCloser(strings.NewReader("<h1>Invalid URL</h1>")),
		}, nil
	}
	return &http.Response{
		StatusCode: http.StatusFound,
		Header:     http.Header{"Location": {"https://archive.ph/Ab123"}},
		Body:       io.NopCloser(strings.NewReader("")),
	}, nil
}

func TestSubmitFormPreservesArticleURL(t *testing.T) {
	const articleURL = "https://www.ft.com/content/article?source=rss&title=one+two"
	archiver := &ArchivePh{submitClient: formReceiver{wantURL: articleURL}}
	got, err := archiver.submit(articleURL)
	if err != nil {
		t.Fatalf("archive submission rejected: %v", err)
	}
	if got != "https://archive.ph/Ab123" {
		t.Fatalf("archive URL = %q, want https://archive.ph/Ab123", got)
	}
}
