FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Java 25 via Eclipse Temurin (supports Audiveris 5.10.2 which requires Java 25)
RUN apt-get update && apt-get install -y wget apt-transport-https gnupg && \
    wget -qO - https://packages.adoptium.net/artifactory/api/gpg/key/public | gpg --dearmor -o /usr/share/keyrings/adoptium.gpg && \
    echo "deb [signed-by=/usr/share/keyrings/adoptium.gpg] https://packages.adoptium.net/artifactory/deb jammy main" \
        > /etc/apt/sources.list.d/adoptium.list && \
    apt-get update && apt-get install -y temurin-25-jdk git && \
    rm -rf /var/lib/apt/lists/*

ENV JAVA_HOME=/usr/lib/jvm/temurin-25
ENV PATH=$JAVA_HOME/bin:$PATH

# Build Audiveris 5.10.2 from source
RUN git clone --branch 5.10.2 --single-branch \
    https://github.com/Audiveris/audiveris.git /src

WORKDIR /src
RUN ./gradlew assembleDist --no-daemon -Dorg.gradle.jvmargs="-Xmx3g" && \
    mkdir -p /opt/audiveris && \
    ARCHIVE=$(find build/distributions/ \( -name "*.tar" -o -name "*.tar.gz" \) | head -1) && \
    ZIP=$(find build/distributions/ -name "*.zip" | head -1) && \
    if [ -n "$ARCHIVE" ]; then \
        tar -xf "$ARCHIVE" -C /opt/audiveris --strip-components=1; \
    else \
        apt-get install -y unzip && unzip -q "$ZIP" -d /tmp/au && mv /tmp/au/*/* /opt/audiveris/; \
    fi && \
    rm -rf /src ~/.gradle

# Install Temurin JRE only for runtime (drop JDK)
RUN apt-get update && apt-get install -y temurin-25-jre && \
    rm -rf /var/lib/apt/lists/*

RUN ln -s /opt/audiveris/bin/Audiveris /usr/local/bin/audiveris

CMD ["audiveris"]
