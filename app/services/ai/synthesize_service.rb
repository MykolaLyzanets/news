# frozen_string_literal: true

module Ai
  class SynthesizeService
    def call(event)
      return fail_result('No OpenAI key', event) unless Config.configured?
      return fail_result('No facts', event) if event.facts.blank?

      result = Json.call(prompt(event), max_output_tokens: 4_000)
      return fail_result(result[:error], event) unless result[:success]

      data = result[:data]
      title = data['title'].to_s.strip
      text = data['text'].to_s.strip
      intro = data['intro'].to_s.strip
      return fail_result('Empty article', event) if title.blank? || text.blank?
      return fail_result('Article too short', event) if text.split.size < NewsDesk::Config.min_publish_words

      { ok: true, title:, intro:, text: }
    rescue StandardError => e
      fail_result(e.message, event)
    end

    private

    def prompt(event)
      <<~TEXT
        Write an original news report from verified facts only.
        Do not rewrite any source sentence by sentence. Do not synonym-spin.
        Do not copy unique phrasing or the source structure. Do not invent facts.
        Use clear news English for readers who want context, not a thin paraphrase.
        Attribute facts to named sources when the facts include them.
        Do not hide that reporting is based on multiple accounts.
        Write as this site's own report, not as a copy of another outlet.
        Add value beyond a single source brief: what happened, why it matters,
        what is confirmed vs unconfirmed, and relevant background from the facts.
        When multiple sources disagree or add detail, say so explicitly.
        Use short paragraphs. Put two or three section headings in the text
        on their own lines in Title Case when the facts support it.
        Write at least #{NewsDesk::Config.min_publish_words} words.
        Prefer #{NewsDesk::Config.min_publish_words}-700 words when facts allow;
        go longer only for major events. Do not pad with filler or repetition.
        If the facts cannot support a substantial report of that length, still
        write the fullest accurate report you can from the facts only — never invent.
        JSON only:
        {"title":"...","intro":"...","text":"..."}
        Event: #{event.title}
        Facts: #{event.facts.to_json}
      TEXT
    end

    def fail_result(error, event)
      NewsDesk::Log.error(error, event:, operation: 'synthesize')
      { ok: false, error: }
    end
  end
end
