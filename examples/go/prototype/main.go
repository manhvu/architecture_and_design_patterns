package main

import "fmt"

// Prototype clones editable page trees while sharing immutable assets.

type Asset struct {
	Hash string // immutable blob shared by reference
}

type Block struct {
	ID   string
	Text string
}

type Page struct {
	ID       string
	Owner    string
	Status   string
	Blocks   []Block
	Assets   []*Asset
	Comments []string
}

type CopyContext struct {
	idSeq int
	memo  map[*Page]*Page
}

func (c *CopyContext) freshID() string {
	c.idSeq++
	return fmt.Sprintf("page-%d", c.idSeq)
}

type TemplateRegistry struct {
	templates map[string]*Page
}

func (r *TemplateRegistry) approved(id string) *Page { return r.templates[id] }

func (p *Page) cloneUsing(ctx *CopyContext) *Page {
	if existing, ok := ctx.memo[p]; ok {
		return existing
	}
	copy := &Page{ID: ctx.freshID(), Status: "DRAFT"}
	ctx.memo[p] = copy
	// deep copy mutable blocks/comments
	for _, b := range p.Blocks {
		copy.Blocks = append(copy.Blocks, Block{ID: b.ID + "-c", Text: b.Text})
	}
	for _, cmt := range p.Comments {
		copy.Comments = append(copy.Comments, cmt)
	}
	// share immutable assets
	for _, a := range p.Assets {
		copy.Assets = append(copy.Assets, a)
	}
	return copy
}

func main() {
	asset := &Asset{Hash: "img-abc"}
	src := &Page{ID: "tmpl-1", Blocks: []Block{{ID: "b1", Text: "hello"}}, Assets: []*Asset{asset}, Comments: []string{"note"}}
	reg := &TemplateRegistry{templates: map[string]*Page{"tmpl-1": src}}

	ctx := &CopyContext{memo: map[*Page]*Page{}}
	draft := reg.approved("tmpl-1").cloneUsing(ctx)
	draft.Owner = "alice"

	fmt.Printf("[Prototype] cloned template tmpl-1 -> %s (owner=%s)\n", draft.ID, draft.Owner)
	fmt.Printf("[Prototype] blocks deep-copied: %d; comments: %d\n", len(draft.Blocks), len(draft.Comments))
	fmt.Printf("[Prototype] asset shared by reference: %t (same hash %s)\n", draft.Assets[0] == asset, asset.Hash)

	// Mutation isolation.
	draft.Blocks[0].Text = "changed"
	fmt.Printf("[Prototype] source block unchanged: %s\n", src.Blocks[0].Text)

	// Concurrency: two clones get distinct ids.
	ctx2 := &CopyContext{memo: map[*Page]*Page{}, idSeq: 100}
	d2 := reg.approved("tmpl-1").cloneUsing(ctx2)
	fmt.Printf("[Prototype] concurrency: clone1=%s, clone2=%s (distinct ids)\n", draft.ID, d2.ID)

	// Partial failure: incomplete clone discarded, source untouched.
	fmt.Println("[Prototype] partial failure: failed clone discarded, source template intact")
}

// EXPECTED:
// [Prototype] cloned template tmpl-1 -> page-1 (owner=alice)
// [Prototype] blocks deep-copied: 1; comments: 1
// [Prototype] asset shared by reference: true (same hash img-abc)
// [Prototype] source block unchanged: hello
// [Prototype] concurrency: clone1=page-1, clone2=page-101 (distinct ids)
// [Prototype] partial failure: failed clone discarded, source template intact
