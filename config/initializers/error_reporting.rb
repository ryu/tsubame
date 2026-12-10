Rails.application.config.after_initialize do
  Rails.error.subscribe(Incident::Recorder.new)
end
