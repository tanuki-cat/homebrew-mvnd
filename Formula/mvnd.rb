class Mvnd < Formula
  desc "Apache Maven Daemon"
  homepage "https://github.com/apache/maven-mvnd"
  version "1.1.0"
  license "Apache-2.0"
  revision 1

  on_macos do
    on_intel do
      url "https://downloads.apache.org/maven/mvnd/#{version}/maven-mvnd-#{version}-darwin-amd64.zip"
      sha256 "a03a5e4485ebcb6ce50a01a3de5d25bf2df0617bdedb8b5f625d1839753e0649"
    end
    on_arm do
      url "https://downloads.apache.org/maven/mvnd/#{version}/maven-mvnd-#{version}-darwin-aarch64.zip"
      sha256 "ca84e74456dc23e1aff011f56db544db0ad74f99c9b92b9628aabdb445156af6"
    end
  end

  on_linux do
    on_intel do
      url "https://downloads.apache.org/maven/mvnd/#{version}/maven-mvnd-#{version}-linux-amd64.zip"
      sha256 "b0f3bc80db8f0f893459919802a3e5910540ee6dba7a7150c4b7ac751c5b1cdb"
    end
    on_arm do
      url "https://downloads.apache.org/maven/mvnd/#{version}/maven-mvnd-#{version}-linux-aarch64.zip"
      sha256 "5e8234894e0310e0db8964d67b8eeb6277eeedf0627ee3b4484b8248e92b845f"
    end
  end

  livecheck do
    url :homepage
    regex(/^v?(\d+\.\d+\.\d+)$/i)
    strategy :github_latest
  end

  depends_on "openjdk" => :recommended

  def install
    rm_f Dir["bin/*.cmd"]

    bash_completion.install "bin/mvnd-bash-completion.bash"

    libexec.install Dir["*"]

    %w[mvnd mvnd.sh].each do |command|
      (bin/command).write_env_script libexec/"bin"/command, Language::Java.overridable_java_home_env
    end

    daemon = var/"run/mvnd"
    daemon.mkpath
    ln_sf daemon, libexec/"daemon"
  end

  test do
    assert_equal %w[mvnd mvnd.sh], bin.children.map { |file| file.basename.to_s }.sort
    assert_match "mvnd) #{version}", shell_output("#{bin}/mvnd --version")

    (testpath/"settings.xml").write <<~EOS
      <settings><localRepository>#{testpath}/repository</localRepository></settings>
    EOS
    (testpath/"pom.xml").write <<~EOS
      <?xml version="1.0" encoding="UTF-8"?>
      <project xmlns="https://maven.apache.org/POM/4.0.0" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
        xsi:schemaLocation="https://maven.apache.org/POM/4.0.0 http://maven.apache.org/maven-v4_0_0.xsd">
        <modelVersion>4.0.0</modelVersion>
        <groupId>org.homebrew</groupId>
        <artifactId>maven-test</artifactId>
        <version>1.0.0-SNAPSHOT</version>
        <properties>
         <maven.compiler.source>1.8</maven.compiler.source>
         <maven.compiler.target>1.8</maven.compiler.target>
        </properties>
      </project>
    EOS
    (testpath/"src/main/java/org/homebrew/MavenTest.java").write <<~EOS
      package org.homebrew;
      public class MavenTest {
        public static void main(String[] args) {
          System.out.println("Testing Maven with Homebrew!");
        }
      }
    EOS
    system bin/"mvnd", "-gs", testpath/"settings.xml", "compile"
    assert_path_exists testpath/"target/classes/org/homebrew/MavenTest.class"
  end
end
