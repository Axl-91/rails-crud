require "bundler"

spec = Bundler.load.specs.find { |gem| gem.name == "capybara" }
abort "No encontré Capybara en el bundle." unless spec

path = File.join(
  spec.full_gem_path,
  "lib/capybara/selenium/driver_specializations/chrome_driver.rb"
)

source = File.read(path)

if source.include?("origin: origin, storageTypes: storage_types_to_clear")
  puts "El parche de Capybara ya está aplicado."
  exit
end

original_clear_call =
  "    execute_cdp('Storage.clearDataForOrigin', origin: '*', storageTypes: storage_types_to_clear)\n"

unless source.include?(original_clear_call)
  abort "No encontré la llamada original de Capybara; revisa la versión instalada."
end

unless source.include?("require 'uri'") || source.include?('require "uri"')
  source = "require 'uri'\n#{source}"
end

original_switch_call = "    switch_to_window(window_handles.first)\n"

unless source.include?(original_switch_call)
  abort "No encontré el punto donde insertar el origen."
end

source.sub!(
  original_switch_call,
  [
    "    uri = URI.parse(@browser.current_url)\n",
    "    origin = uri.origin if uri.is_a?(URI::HTTP)\n",
    "\n",
    original_switch_call
  ].join
)

source.sub!(
  original_clear_call,
  "    execute_cdp('Storage.clearDataForOrigin', origin: origin, storageTypes: storage_types_to_clear) if origin\n"
)

File.write(path, source)
puts "Parche de Capybara aplicado."
