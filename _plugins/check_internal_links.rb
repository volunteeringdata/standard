# Checks that every link between pages of the built site works, including
# links to an identifier in a page or an SVG file, such as a heading. Enable
# it with check_internal_links in _config.yml. See link_checks.rb.
Jekyll::Hooks.register :site, :post_write, priority: :low do |site|
  next unless site.config["check_internal_links"]

  check = "Internal links"
  dest  = File.expand_path(site.dest)
  host  = LinkChecks.site_host(site)

  # The file served for a path, as GitHub Pages serves it
  served_file = lambda do |path|
    target = File.expand_path(File.join(dest, path))
    next nil unless target == dest || target.start_with?(File.join(dest, ""))

    [target, File.join(target, "index.html"), "#{target}.html"].find { |candidate| File.file?(candidate) }
  end

  checked = 0

  LinkChecks.documents(site).each do |path, document|
    page = "/#{LinkChecks.relative(site, path)}"

    LinkChecks.each_link(document) do |href, element, name|
      next if LinkChecks.excluded?(site, href)

      checked += 1
      where = "#{LinkChecks.relative(site, path)}:#{element.line}: #{href}"

      begin
        uri = URI(href)
      rescue URI::InvalidURIError
        LinkChecks.record(check, "#{where} (not a valid URL)")
        next
      end

      if uri.scheme || uri.host
        # Links to the site's own address should be relative, so that they
        # work in development and in any deployment. Metadata such as the
        # canonical address needs to be absolute, and is not checked.
        if host && uri.host == host && %w[a area].include?(name)
          LinkChecks.record(check, "#{where} (link to the site's own address, should be relative)")
        end
        next
      end

      target =
        if uri.path.to_s.empty?
          path
        else
          served_file.call(CGI.unescape(URI.join("https://site.invalid#{page}", uri.path).path))
        end

      unless target
        LinkChecks.record(check, "#{where} (no such page or file)")
        next
      end

      fragment = uri.fragment.to_s
      next if fragment.empty? || fragment.start_with?(":~:")
      next unless target.end_with?(".html", ".svg")

      unless LinkChecks.ids(target).include?(CGI.unescape(fragment))
        LinkChecks.record(check, "#{where} (no element with id \"#{CGI.unescape(fragment)}\" in #{LinkChecks.relative(site, target)})")
      end
    end
  end

  Jekyll.logger.info("#{check}:", "checked #{checked} link(s) in #{LinkChecks.documents(site).size} page(s).")
end
