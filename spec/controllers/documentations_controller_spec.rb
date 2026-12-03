# frozen_string_literal: true

require 'rails_helper'

RSpec.describe DocumentationsController, type: :controller do
  let(:documentation) { create(:documentation) }
  let(:user) { create(:confirmed_user) }

  it 'allows access to documentations#show' do
    get :show, params: { id: documentation.id }

    expect(response).to be_successful
  end

  context 'for a visitor' do
    it 'asks to sign in before #edit' do
      get :edit, params: { id: documentation.id }

      expect(response).to redirect_to(new_user_session_path)
    end
  end

  context 'for a user without the documentation admin role' do
    before { user.has_role!(:owner, documentation) }

    it 'prevents #edit' do
      stub_sign_in user
      get :edit, params: { id: documentation.id }

      expect(response).to redirect_to(root_path)
      expect(flash[:alert]).to eq("You can't access that - sorry!")
    end
  end

  context 'for a user with the documentation admin role' do
    let(:user) { create(:confirmed_user, :documentation_admin) }

    it 'allows #edit' do
      stub_sign_in user
      get :edit, params: { id: documentation.id }

      expect(response).to be_successful
    end

    it 'updates the text' do
      stub_sign_in user
      patch :update, params: { id: documentation.id, documentation: { title: 'A new title' } }

      expect(response).to redirect_to(documentation_path(documentation))
      expect(documentation.reload.title).to eq('A new title')
    end
  end

  context 'for a superadmin' do
    let(:user) { create(:confirmed_user, :superadmin) }

    it 'allows #edit' do
      stub_sign_in user
      get :edit, params: { id: documentation.id }

      expect(response).to be_successful
    end
  end
end
