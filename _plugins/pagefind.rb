# Index the built site for search with Pagefind (https://pagefind.app), run through npx.
Jekyll::Hooks.register :site, :post_write do |site|
  next unless site.config["pagefind"]

  unless system("npx", "--yes", "pagefind", "--site", site.dest)
    raise "Pagefind indexing failed. Node.js is required, or set `pagefind: false` in _config.yml."
  end
end
