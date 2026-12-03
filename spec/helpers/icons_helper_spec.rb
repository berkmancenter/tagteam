# frozen_string_literal: true

require 'rails_helper'

RSpec.describe IconsHelper, type: :helper do
  describe '#fa_icon' do
    it 'renders a Font Awesome icon' do
      expect(helper.fa_icon('gear')).to eq('<i class="fa fa-gear"></i>')
    end

    it 'accepts the name as a symbol' do
      expect(helper.fa_icon(:gear)).to eq('<i class="fa fa-gear"></i>')
    end

    it 'adds the classes it is given' do
      expect(helper.fa_icon('gear', class: 'text-warning fa-spin')).to eq('<i class="fa fa-gear text-warning fa-spin"></i>')
    end

    it 'marks brand icons as such' do
      expect(helper.fa_icon('square-facebook')).to eq('<i class="fa fa-brands fa-square-facebook"></i>')
      expect(helper.fa_icon('x-twitter')).to include('fa-brands')
    end

    it 'passes other options on as attributes' do
      icon = Capybara.string(helper.fa_icon('plus', title: 'Add a tag', data: { role: 'add' })).find('i')

      expect(icon[:title]).to eq('Add a tag')
      expect(icon['data-role']).to eq('add')
      expect(icon[:class]).to eq('fa fa-plus')
    end

    it 'accepts options with string keys' do
      expect(helper.fa_icon('gear', 'class' => 'big', 'text' => 'Settings')).to eq('<i class="fa fa-gear big"></i> Settings')
    end

    it 'puts the text after the icon' do
      expect(helper.fa_icon('bolt', text: 'TagTeam')).to eq('<i class="fa fa-bolt"></i> TagTeam')
    end

    it 'puts the text before the icon when asked to' do
      expect(helper.fa_icon('caret-down', text: 'Date tagged', right: true)).to eq('Date tagged <i class="fa fa-caret-down"></i>')
    end

    it 'escapes the text' do
      html = helper.fa_icon('bolt', text: '<b>bold</b>')

      expect(html).to eq('<i class="fa fa-bolt"></i> &lt;b&gt;bold&lt;/b&gt;')
      expect(html).to be_html_safe
    end

    it 'keeps text that is already safe HTML' do
      expect(helper.fa_icon('bolt', text: '<b>bold</b>'.html_safe)).to eq('<i class="fa fa-bolt"></i> <b>bold</b>')
    end

    it 'renders the icon alone when the text is blank' do
      expect(helper.fa_icon('bolt', text: '')).to eq('<i class="fa fa-bolt"></i>')
    end
  end
end
