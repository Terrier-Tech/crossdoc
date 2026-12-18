# frozen_string_literal: true

require 'crossdoc/builder'
require_relative 'test_helper'

class TestPaginator < Minitest::Test
  def test_overflow
    builder = CrossDoc::Builder.new(page_margin: '1.0in')
    builder.page do |page|
      page.div do |content|
        content.node 'p' do |paragraph|
          paragraph.default_font size: 12, color: '#000000'
          paragraph.padding.set_all 4
          paragraph.text = 'Paragraph 1'
        end
        content.node 'p' do |paragraph|
          paragraph.default_font size: 12, color: '#000000'
          paragraph.padding.set_all 4
          paragraph.text = 'Paragraph 2'
        end
        content.node 'p' do |paragraph|
          # This paragraph should be so large that it overflows onto the next page.
          # Since the paragraph is unsplittable, it should be entirely moved onto the next page.
          paragraph.default_font size: 72, color: '#000000'
          paragraph.padding.set_all 4
          paragraph.text = <<-EOF.squish
          Paragraph 3 Lorem ipsum dolor sit amet, consectetur adipiscing elit. Sed vel tortor
          vitae nibh bibendum convallis. Phasellus mauris tellus, dapibus hendrerit
          turpis in, luctus imperdiet felis. Nunc hendrerit quis urna quis
          pharetra. Sed porttitor, nisi vitae ultrices lacinia, augue nulla
          efficitur nisi, nec mattis lorem nunc a turpis. Nulla vestibulum cursus
          tortor, ut porta purus molestie a. Integer convallis justo at mi lacinia,
          vitae euismod nibh condimentum. Pellentesque ut libero orci. Pellentesque
          at lacus a nulla auctor venenatis. Sed metus massa, tincidunt at ornare
          nec, tincidunt sed justo.
          EOF
        end
        content.node 'p' do |paragraph|
          paragraph.default_font size: 12, color: '#000000'
          paragraph.padding.set_all 4
          paragraph.text = 'Paragraph 4'
        end
      end
    end

    doc = builder.to_doc
    write_doc doc, 'pagination', paginate: 3

    # Paginator should split the document into 3 pages:
    # 1. paragraphs 1 & 2
    # 2. paragraph 3
    # 3. paragraph 4
    assert_equal(3, doc.pages.length)
  end

  def test_ordered_list_numbering_continues_across_pages
    # 45 items of 40px on 720px pages: 18 items per page
    results = [nil, 'P'].map do |child_tag|
      items = 45.times.map do |index|
        child = { tag: child_tag || 'TEXT', text: "Item #{index + 1}" }
        child[:box] = { x: 0, y: 0, width: 500, height: 40 } if child_tag
        { tag: 'LI',
          box: { x: 0,
                 y: index * 40,
                 width: 500,
                 height: 40 },
          children: [child] }
      end
      list =
        { tag: 'OL',
          list_style: 'decimal',
          box: { x: 0,
                 y: 0,
                 width: 540,
                 height: 1800 },
          children: items }
      doc = CrossDoc::Document.new(
        page_width: 612,
        page_height: 792,
        page_margin:
        { top: 36,
          right: 36,
          bottom: 36,
          left: 36 },
        pages: [{ children: [list] }]
      )

      CrossDoc::Paginator.new(num_levels: 6).run doc

      doc.pages.map { it.children.first.start }
    end

    assert_equal([[nil, 19, 37], [nil, 19, 37]], results)
  end
end
