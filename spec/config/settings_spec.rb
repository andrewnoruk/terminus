# frozen_string_literal: true

require "hanami_helper"

RSpec.describe Terminus::Settings do
  let(:settings) { Hanami.app[:settings] }

  describe "#export_version" do
    it "answers upstream version for fork tag" do
      allow(settings).to receive(:git_tag).and_return("0.85.0-fork.1")
      expect(settings.export_version).to eq("0.85.0")
    end

    it "answers version for upstream tag" do
      allow(settings).to receive(:git_tag).and_return("1.2.3")
      expect(settings.export_version).to eq("1.2.3")
    end

    it "answers empty string without tag" do
      allow(settings).to receive(:git_tag).and_return("")
      expect(settings.export_version).to eq("")
    end
  end
end
