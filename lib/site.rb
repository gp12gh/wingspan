# frozen_string_literal: true

# The whole website, has many Issues and two Indexes
class Site
  attr_reader :catalogue, :index_english, :index_latin, :config

  def initialize
    @issues = Issueslist.new(self)
    # List of index terms and, for each, a list of article slugs:
    @index_english = Hash.new { |h, k| h[k] = [] }
    @index_latin = Hash.new { |h, k| h[k] = [] }
    @catalogue = {} # list of article titles for use by the index builder
    @config = Configurator.new
  end

  def build
    puts "Compiling #{@config.get(:folder_source)}"
    load_manifest
    build_whole_site
  end

  def listen
    folder = @config.get(:folder_source)
    puts "Watching #{folder}. Press Enter to exit"
    listener = Listen.to(folder) do |changed, added, _removed|
      (changed + added).each { |f| refresh_file(f) }
    end
    listener.start
    gets
    listener.stop
  end

  private

  def one_manifest_line(str, current_issue)
    this_issue = current_issue
    if str =~ /^[0-9-]/
      this_issue = Issue.new(manifest_line: str, site: self)
      @issues.add(this_issue)
    elsif (md = /^\s+(\w+)\s*(.*)$/.match(str))
      raise "Manifest format error: no issue for article #{md[1]}" unless this_issue

      Article.new(site: self, grub: md[1], title: md[2], issue: this_issue)
    end
    this_issue
  end

  def load_manifest
    @issues.empty
    this_issue = nil
    manifest_file = @config.get(:filespec_manifest) 
    File.foreach(manifest_file) do |s|
      next if s[0] == '#'

      this_issue = one_manifest_line(s, this_issue)
    end
    abort "Error: no issue found in #{manifest_file}" unless this_issue
    this_issue.set_as_index # The last issue in the manifest is the index_page issue
  end

  def locate_article(slug)
    md = /^(\d+)(\w+)$/.match(slug)
    raise "Malformed slug: #{slug}" unless md

    issue = @issues.locate_issue(md[1])
    raise "Issue not found: #{md[1]}" unless issue

    article = issue.find_article(md[2])
    raise "Article not found: #{md[2]} in issue #{md[1]}" unless article

    article
  end

  def copy_css
    filename = 'bcstyle.css'
    filespec_in = File.join(@config.get(:folder_source), filename)
    filespec_out = File.join(@config.get(:folder_output), filename)
    filespec_backup = filespec_in.clone.insert(-5, Time.now.to_i.to_s)
    FileUtils.cp(filespec_out, filespec_backup)
    FileUtils.cp(filespec_in, filespec_out)
    puts "Copied #{filespec_out} to #{filespec_backup}"
    puts "Copied #{filespec_in} to #{filespec_out}"
  end

  def copy_js
    filename = 'bc.js'
    filespec_in = File.join(@config.get(:folder_source), filename)
    filespec_out = File.join(@config.get(:folder_output), filename)
    FileUtils.cp(filespec_in, filespec_out)
  end

  def build_whole_site
    @issues.build_all
    make_issues_page
    Index.new(self, false).make_index_page
    Index.new(self, true).make_index_page
    copy_css
    copy_js
  end

  def make_issues_page
    @issues.make_issues_page(@config.get(:folder_output))
  end

  def refresh_file(filespec)
    slug = File.basename(filespec, '.*')
    puts slug
    case slug
    when 'bcstyle'
      copy_css
    when /bcstyle\d+/
      # ignore
    when 'manifest'
      build
    else
      locate_article(slug).write_html
    end
  end
end
