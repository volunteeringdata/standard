# Checks that no page links to, or loads, a resource over plain HTTP, which
# browsers flag as insecure or block. Enable it with check_insecure_links in
# _config.yml. See link_checks.rb.
Jekyll::Hooks.register :site, :post_write, priority: :low do |site|
  next unless site.config["check_insecure_links"]

  check = "Insecure links"
  host  = LinkChecks.site_host(site)

  checked = 0

  LinkChecks.documents(site).each do |path, document|
    LinkChecks.each_link(document) do |href, element, _name|
      next if LinkChecks.excluded?(site, href)

      checked += 1
      next unless href.downcase.start_with?("http://")

      # The development server serves the site itself over HTTP
      begin
        next if host && URI(href).host == host
      rescue URI::InvalidURIError
        nil
      end

      LinkChecks.record(check, "#{LinkChecks.relative(site, path)}:#{element.line}: #{href} (use https://)")
    end
  end

  Jekyll.logger.info("#{check}:", "checked #{checked} link(s) in #{LinkChecks.documents(site).size} page(s).")
end
