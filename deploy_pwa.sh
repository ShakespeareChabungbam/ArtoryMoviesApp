#!/bin/bash
cd /Users/shakespeare/Documents/website/ArtoryMoviesApp

# Build the web app
echo "Building Flutter Web App..."
flutter build web --base-href "/ArtoryMoviesApp/" --release

# Navigate to the build output
cd build/web

# Initialize a new git repository in the build folder
git init
git checkout -b gh-pages

# Add all the build files
git add .
git commit -m "Deploy Web App"

# Push to the remote repository using the configured Git credential helper
REMOTE_URL="https://github.com/ShakespeareChabungbam/ArtoryMoviesApp.git"
echo "Pushing to GitHub Pages..."
git push --force $REMOTE_URL gh-pages:gh-pages

echo ""
echo "=================================================="
echo "✅ DEPLOYMENT SUCCESSFUL!"
echo "Your app will be available online in ~2 minutes at:"
echo "👉 https://ShakespeareChabungbam.github.io/ArtoryMoviesApp"
echo "=================================================="
