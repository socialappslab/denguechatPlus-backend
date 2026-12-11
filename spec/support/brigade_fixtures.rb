# frozen_string_literal: true

# Minimal records for brigade stats, rewards and risk specs. The FactoryBot factories predate the current schema.
module BrigadeFixtures
  def fixture_city(name = 'Iquitos')
    country = Country.create!(name: "#{name} country")
    state = State.create!(name: "#{name} state", country:)
    City.create!(name:, country:, state:)
  end

  def fixture_sector(city, name: 'Sector')
    Neighborhood.create!(name:, city:, state: city.state, country: city.country)
  end

  def fixture_team(sector:, wedge: Wedge.create!(name: 'Cuña'), name: 'Brigada')
    Team.create!(name:, sector:, wedge:, organization: fixture_organization)
  end

  def fixture_organization
    @fixture_organization ||= Organization.create!(name: 'Organización')
  end

  def fixture_member(team, first_name: 'Ana', role: 'brigadista')
    sector = team.sector
    profile = UserProfile.create!(first_name:, last_name: 'Test', team:, city: sector.city, neighborhood: sector,
                                  organization: team.organization)
    account = UserAccount.create!(username: "#{first_name.downcase}-#{SecureRandom.hex(4)}",
                                  password: 'password123', user_profile: profile)
    account.roles << Role.find_or_create_by!(name: role)
    account
  end

  def fixture_house(wedge:, sector:, tariki_status: false, discarded_at: nil)
    House.create!(wedge:, neighborhood: sector, city: sector.city, state: sector.state, country: sector.country,
                  tariki_status:, discarded_at:)
  end

  def fixture_block(name, houses: [], members: [])
    block = HouseBlock.create!(name:)
    houses.each { |house| HouseBlockHouse.create!(house_block: block, house:) }
    members.each { |account| UserProfileHouseBlock.create!(house_block: block, user_profile: account.user_profile) }
    block
  end

  def permission_option(value)
    @permission_options ||= {}
    @permission_options[value] ||= begin
      question = Question.create!(questionnaire: fixture_questionnaire, question_text_es: 'Permiso')
      Option.create!(question:, value:, name_es: "Opción #{value}")
    end
  end

  def fixture_questionnaire
    @fixture_questionnaire ||= Questionnaire.create!(name: 'Cuestionario')
  end

  def fixture_visit(account:, house:, visited_at:, permission: '1', team: account.user_profile.team)
    Visit.create!(user_account: account, house:, team:, visited_at:, status: 'green',
                  questionnaire: fixture_questionnaire, visit_permission_option: permission_option(permission))
  end

  def fixture_inspection(visit, color:)
    @breeding_site_type ||= BreedingSiteType.create!(name: 'Tanque')
    Inspection.create!(visit:, color:, breeding_site_type: @breeding_site_type,
                       created_by: visit.user_account, treated_by: visit.user_account)
  end

  def fixture_house_status(house, date:, status:)
    HouseStatus.create!(house:, date:, status:, wedge: house.wedge, neighborhood: house.neighborhood,
                        city: house.city, country: house.country)
  end

  def auth_headers_for(account)
    payload = { account_id: account.id, app: 'dengue_chat_plus', verify_aud: true }
    { 'X-Authorization' => "Bearer #{JWTSessions::Session.new(payload:).login[:access]}" }
  end
end

RSpec.configure do |config|
  config.include BrigadeFixtures
end
