# frozen_string_literal: true

module OrbVersion
  # The version `circleci orb publish promote ... <bump>` will publish when
  # `published_version` is the current latest.
  def self.next_version(published_version, bump)
    major, minor, patch = Gem::Version.new(published_version).segments
    case bump
    when 'patch' then [major, minor, patch + 1]
    when 'minor' then [major, minor + 1, 0]
    when 'major' then [major + 1, 0, 0]
    else raise ArgumentError, "unknown bump #{bump.inspect}; expected patch, minor or major"
    end.join('.')
  end
end
