# frozen_string_literal: true

FactoryBot.define do
  factory :country do
    sequence(:name) { |n| "Country #{n}" }
  end

  factory :state do
    sequence(:name) { |n| "State #{n}" }
    country
  end

  factory :city do
    sequence(:name) { |n| "City #{n}" }
    state
    country { state.country }
  end

  factory :neighborhood do
    sequence(:name) { |n| "Neighborhood #{n}" }
    city
    state { city.state }
    country { city.country }
  end
end
