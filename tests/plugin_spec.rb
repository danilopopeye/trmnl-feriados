# frozen_string_literal: true

require 'json'

# This plugin's tests, run with `trmnlp test` (add `--report report` for a page of every screen it drew).
# Docs: https://github.com/usetrmnl/trmnlp#testing-plugins
RSpec.describe 'Próximo Feriado' do
  API = 'https://feriados.niceatc.api.br/'

  # Canned answers from tests/fixtures, picked by the year and state each polling url asks for.
  # A state without a fixture (the publishable-recipe check draws the first and last UF) gets the national list.
  let(:mocks) { { "#{API}*" => ->(request) { { json: fixture_for(request[:url]) } } } }

  # The values of the custom fields in src/settings.yml to test with.
  let(:custom_fields) { { 'estado' => '', 'incluir_facultativos' => false, 'quantidade' => 6 } }

  # Every view on TRMNL's devices, a failing API and every select option, checked for page errors and leaked values.
  it_behaves_like 'a publishable recipe'

  describe 'the full view' do
    it 'shows the next holiday with a countdown, then the ones after it' do
      screen = trmnl.render(view: 'full', now: '2026-12-21T12:00:00Z', custom_fields:, mocks:)

      expect(screen).to have_text('Natal')
      expect(screen).to have_text('DEZEMBRO')
      expect(screen).to have_text('sexta-feira')
      expect(screen).to have_text('Faltam')
      expect(screen).to have_text('4 dias')
      expect(screen).to have_text('Ano Novo')
      expect(screen).to have_text('sex, 1 Jan · em 11 dias')
      expect(screen).to have_text('Sexta-Feira Santa')
      expect(screen).to have_text('sex, 26 Mar · em 95 dias')
      expect(screen).to have_text('Dia de Tiradentes')
      expect(screen).to have_text('Dia do Trabalho')
      expect(screen).to have_no_text('Depois')
      expect(screen).to have_no_overflow
      expect(screen).to have_no_problems
    end

    it 'counts down to one day and to none' do
      tomorrow = trmnl.render(view: 'full', now: '2026-12-24T12:00:00Z', custom_fields:, mocks:)
      expect(tomorrow).to have_text('Falta')
      expect(tomorrow).to have_text('1 dia')

      today = trmnl.render(view: 'full', now: '2026-12-25T12:00:00Z', custom_fields:, mocks:)
      expect(today).to have_text('Hoje')
      expect(today).to have_text('É feriado')
    end

    it 'carries on across New Year' do
      screen = trmnl.render(view: 'full', now: '2026-12-31T12:00:00Z', custom_fields:, mocks:)

      expect(screen).to have_text('Ano Novo')
      expect(screen).to have_text('JANEIRO')
      expect(screen).to have_text('sexta-feira')
      expect(screen).to have_text('Sexta-Feira Santa')
    end

    it 'shows New Year even when the next year has not been polled yet' do
      screen = trmnl.render(view: 'full', now: '2026-12-31T12:00:00Z', custom_fields:,
                            mocks: { "#{API}*ano=2026*" => ->(request) { { json: fixture_for(request[:url]) } },
                                     "#{API}*ano=2027*" => { status: 500 } })

      expect(screen).to have_text('Ano Novo')
      expect(screen).to have_text('Falta')
      expect(screen).to have_text('1 dia')
    end

    it 'adds the state holidays when a state is chosen' do
      screen = trmnl.render(view: 'full', now: '2026-07-01T12:00:00Z',
                            custom_fields: custom_fields.merge('estado' => 'sp'), mocks:)

      expect(screen).to have_text('SP')
      # The name is clamped to one line, so a long one shows cut short with an ellipsis.
      expect(screen).to have_text('Revolução')
      expect(screen).to have_text('JULHO')
      expect(screen).to have_text('quinta-feira')
    end

    it 'lists each date once, as its strongest type' do
      screen = trmnl.render(view: 'full', now: '2026-11-16T12:00:00Z',
                            custom_fields: custom_fields.merge('estado' => 'rj', 'incluir_facultativos' => true), mocks:)

      expect(screen).to have_text('Consciência Negra', count: 1)
      expect(screen).to have_no_text('Estadual')
    end

    it 'hides optional points unless asked for' do
      hidden = trmnl.render(view: 'full', now: '2026-02-10T12:00:00Z', custom_fields:, mocks:)
      expect(hidden).to have_text('Sexta-Feira Santa')
      expect(hidden).to have_no_text('Carnaval')

      shown = trmnl.render(view: 'full', now: '2026-02-10T12:00:00Z',
                           custom_fields: custom_fields.merge('incluir_facultativos' => true), mocks:)
      expect(shown).to have_text('Carnaval')
      expect(shown).to have_text('Próximo ponto facultativo')
    end

    it 'lists as many as the quantity asks' do
      screen = trmnl.render(view: 'full', now: '2026-10-01T12:00:00Z',
                            custom_fields: custom_fields.merge('quantidade' => 1), mocks:)

      expect(screen).to have_text('Dia de Finados')
      expect(screen).to have_no_text('Proclamação da República')
    end

    it 'says so when the API fails' do
      screen = trmnl.render(view: 'full', now: '2026-12-21T12:00:00Z', custom_fields:, mocks: { "#{API}*" => { status: 500 } })

      expect(screen).to have_text('Sem dados de feriados')
      expect(screen).to have_no_problems
    end
  end

  describe 'the smaller views' do
    %w[half_horizontal half_vertical quadrant].each do |view|
      it "show the next holiday on #{view}" do
        screen = trmnl.render(view:, now: '2026-12-21T12:00:00Z', custom_fields:, mocks:)

        expect(screen).to have_text('Natal')
        expect(screen).to have_text('4 dias')
        expect(screen).to have_no_overflow
        expect(screen).to have_no_problems
      end
    end
  end

  def fixture_for(url)
    year = url[/ano=(\d{4})/, 1] || '2026'
    state = url[/estado=([a-z]{2})/i, 1]&.downcase
    path = File.expand_path("fixtures/#{[state, year].compact.join('-')}.json", __dir__)
    path = File.expand_path("fixtures/nacionais-#{year}.json", __dir__) unless File.exist?(path)
    JSON.parse(File.read(path))
  end
end
