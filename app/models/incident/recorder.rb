class Incident::Recorder
  PROCESS_EXITS = [ SystemExit, SignalException ].freeze

  def report(error, handled:, severity:, context:, source: nil)
    return if PROCESS_EXITS.any? { |exit_class| error.is_a?(exit_class) }

    Rails.logger.info({ event: "error.reported", error: error.class.name, message: error.message, handled:, severity:, source: }.to_json)
    Incident.create!(error_class: error.class.name, message: error.message.truncate(1_000), source: source) unless handled
  end
end
