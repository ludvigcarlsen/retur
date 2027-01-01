require "xcodeproj"

PROJ = "ios/Runner.xcodeproj"
TEST_TARGET = "WidgetSnapshots"
EXCLUDE = ["RuterShortcutBundle.swift"]

project = Xcodeproj::Project.open(PROJ)
project.targets.select { |t| t.name == TEST_TARGET }.each(&:remove_from_project)

widget = project.targets.find { |t| t.name == "TripWidget" } or abort "TripWidget target not found"

test = project.new_target(:unit_test_bundle, TEST_TARGET, :ios, "16.0")

group = project.main_group.find_subpath("WidgetSnapshots", true)
group.set_source_tree("SOURCE_ROOT")
group.set_path("WidgetSnapshots")
render_ref = group.new_reference("RenderWidgets.swift")
test.source_build_phase.add_file_reference(render_ref)

widget.source_build_phase.files.each do |bf|
  ref = bf.file_ref
  next unless ref
  next if EXCLUDE.include?(File.basename(ref.path.to_s))
  test.source_build_phase.add_file_reference(ref)
end

widget.resources_build_phase.files.each do |bf|
  ref = bf.file_ref
  test.resources_build_phase.add_file_reference(ref) if ref
end

test.build_configurations.each do |c|
  s = c.build_settings
  s["PRODUCT_NAME"] = "$(TARGET_NAME)"
  s["SWIFT_VERSION"] = "5.0"
  s["IPHONEOS_DEPLOYMENT_TARGET"] = "16.0"
  s["GENERATE_INFOPLIST_FILE"] = "YES"
  s["PRODUCT_BUNDLE_IDENTIFIER"] = "com.example.rutershortcut.widgetsnapshots"
  s["CODE_SIGNING_ALLOWED"] = "NO"
  s["TARGETED_DEVICE_FAMILY"] = "1,2"
  s["SWIFT_EMIT_LOC_STRINGS"] = "NO"
  s["SWIFT_ACTIVE_COMPILATION_CONDITIONS"] = "DEBUG"
end

project.save

scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(test)
scheme.add_test_target(test)
scheme.save_as(PROJ, TEST_TARGET, true)

puts "#{TEST_TARGET}: #{test.source_build_phase.files.count} sources, #{test.resources_build_phase.files.count} resources"
