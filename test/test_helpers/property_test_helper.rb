module PropertyTestHelper
  def property_seed
    ENV.fetch("PROPERTY_SEED") { Minitest.seed }.to_i
  end

  def for_all(runs: 100)
    random = Random.new(property_seed)
    runs.times do |run|
      yield random
    rescue Minitest::Assertion => error
      raise error.class, "#{error.message}\nFalsified on run #{run}. Reproduce with PROPERTY_SEED=#{property_seed}", error.backtrace
    end
  end
end
