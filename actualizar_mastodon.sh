#!/bin/bash

set -e

DIR=$(pwd)
LIVE=$DIR/../live

cd $LIVE
git fetch
# Read the options from a file
SAVEIFS=$IFS   # Save current IFS (Internal Field Separator)
IFS=$'\n'      # Change IFS to newline char
options=$(git tag -l --sort authordate | tail -n 9)
options=($options) # split the `names` string into an array by the same name
IFS=$SAVEIFS   # Restore original IFS

# Display the menu and get user input
printf "\nElige una versión para obtener. Si hay conflictos, tendrás que resolverlos.\n"
select opt in "${options[@]}" "Exit"; do
    case $opt in
        *)
            printf "\nObteniendo tag $opt y aplicando parche...\n"
            git checkout .
            git checkout $opt
            git apply $DIR/mastoes.diff
            break
            ;;
    esac
done

printf "\nInstalando dependencias (bundle install)..."
git -C "$(rbenv root)"/plugins/ruby-build pull
RUBY_CONFIGURE_OPTS=--with-jemalloc rbenv install
bundle install

printf "\nInstalando dependencias (yarn install --immutable)..."
yarn install --immutable

printf "\nAparte de precompilar assets, sigue cualquier instrucción adicional y pulsa enter para continuar: https://github.com/mastodon/mastodon/releases/tag/$opt"

read -s -n 1

printf "\nInstalando temas y precompilando assets...\n"
cd $DIR
echo "$(pwd)"
#./actualizar_temas.sh
cd $LIVE

# Comentar si ya se está ejecutando actualizar_temas.sh
RAILS_ENV=production bundle exec rails assets:precompile

printf "\nReiniciando servicios..."
sudo systemctl reload-or-restart mastodon-{web,streaming,sidekiq-*}

printf "\n¡Actualización completada! Revisa que todo funciona correctamente.\n"
