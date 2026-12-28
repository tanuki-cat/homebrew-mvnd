class MvndAT1 < Formula
  desc "Apache Maven Daemon"
  homepage "https://github.com/apache/maven-mvnd"
  version "1.0.3"
  license "Apache-2.0"
  revision 1

  on_macos do
    on_intel do
      url "https://archive.apache.org/dist/maven/mvnd/#{version}/maven-mvnd-#{version}-darwin-amd64.zip"
      sha256 "ef2aa64f6db5811af56172a29343a65c59b4c0d49fb0dc6f116b1a25b6648ce6"
    end
    on_arm do
      url "https://archive.apache.org/dist/maven/mvnd/#{version}/maven-mvnd-#{version}-darwin-aarch64.zip"
      sha256 "6584b99a97b447d298e27e71dcdf5838d458b99fcb87d6105a8b57c8181cfc51"
    end
  end

  on_linux do
    depends_on arch: :x86_64
    url "https://archive.apache.org/dist/maven/mvnd/#{version}/maven-mvnd-#{version}-linux-amd64.zip"
    sha256 "3090bd3c61cb6af4fd7fe84bcec3d914104f26d02ff32fe881fc73c5bd1746c9"
  end

  livecheck do
    skip "Pinned to the archived 1.0.3 release"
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
