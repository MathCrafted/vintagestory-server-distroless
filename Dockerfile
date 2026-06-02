# A Dockerfile to run a Vintage Story server
# Developed by Mathcrafted for the benefit of society or something

# Build Arguments:
#  - majorVersion: the '1' in '1.22.2'; should probably be left alone
#  - minorVersion: the '22' in '1.22.2'
#  - patchVersion: the '2' in '1.22.2'
#
#  - dotnetVersion: the version needed depends on the version of Vintage Story; google which one is needed

# Environment Variables:
#  - PORT: which port the game is available on; mostly here as an example for me lol

# Directories:
#  - /srv/gameserver/data/vintagestory: the place where your save, server config, and mods live;
#                                         should be mounted as a volume
#  - /dev/null: the place where my sanity goes


###########
# Builder #
###########

# Setup
FROM alpine:3.23.4 AS builder
WORKDIR /distroless
RUN mkdir -p /srv/gameserver/vintagestory\
    && mkdir -p /srv/gameserver/data/vintagestory

# Build Variables
ARG majorVersion=1
ARG minorVersion=22
ARG patchVersion=2

ARG dotnetVersion=10

# Install Dotnet
RUN apk add --no-cache gcompat dotnet${dotnetVersion}-sdk

# Install server
ADD --unpack=true https://cdn.vintagestory.at/gamefiles/stable/vs_server_linux-x64_${majorVersion}.${minorVersion}.${patchVersion}.tar.gz /srv/gameserver/vintagestory

# Collect files for:

# Server
RUN cp -r /srv /distroless/srv\
    && for file in $(ldd /srv/gameserver/vintagestory/VintagestoryServer | grep "=>" | awk '{print $3}'); do mkdir -p ./$(dirname ${file}); cp /${file} ./${file}; done

# Dotnet
RUN mkdir -p ./$(dirname $(type dotnet | awk '{print $3}'))\
    && cp /$(type dotnet | awk '{print $3}') ./$(type dotnet | awk '{print $3}')\
    && for file in $(ldd $(type dotnet | awk '{print $3}') | grep "=>" | awk '{print $3}'); do mkdir -p ./$(dirname ${file}); cp /${file} ./${file}; done
RUN mkdir -p ./usr/lib/\
    && cp -r /usr/lib/dotnet/ ./usr/lib/

#########
# Debug #
#########

# Busybox
RUN mkdir -p ./$(dirname $(type busybox | awk '{print $3}'))\
    && cp /$(type busybox | awk '{print $3}') ./$(type busybox | awk '{print $3}')

# /bin/sh
RUN mkdir -p ./$(dirname $(type sh | awk '{print $3}'))\
    && cp /$(type sh | awk '{print $3}') ./$(type sh | awk '{print $3}')\
    && for file in $(ldd $(type sh | awk '{print $3}') | grep "=>" | awk '{print $3}'); do mkdir -p ./$(dirname ${file}); cp /${file} ./${file}; done


##############
# Distroless #
##############

# Copy stuff into Distroless
FROM scratch
WORKDIR /
COPY --from=builder /distroless /

# Runtime Variables
ENV PORT=42420

# Expose port
EXPOSE ${PORT}/udp
EXPOSE ${PORT}/tcp

# Set run command
WORKDIR /srv/gameserver/vintagestory
ENTRYPOINT ["dotnet", "./VintagestoryServer.dll", "--dataPath=/srv/gameserver/data/vintagestory", "--port=${PORT}"]


#########
# Debug #
#########

#RUN busybox ls -R /
