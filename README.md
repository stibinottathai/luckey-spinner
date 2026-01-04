# Lucky Spinner Wheel

A beautiful Flutter application that implements a spinning wheel for random selection. Perfect for games, giveaways, or any situation where you need to pick a random winner!

## Features

- **Smooth Animations**: Realistic spinning animation with ease-out curve
- **Customizable**: Easy to modify the list of participants
- **Winner Dialog**: Beautiful dialog showing the selected winner with celebration emoji
- **Responsive Design**: Works on mobile, desktop, and web
- **Dark/Light Theme Support**: Includes both light and dark theme configurations
- **Clean UI**: Modern design with yellow accent color (#F2F20D)

## How It Works

1. The wheel displays 12 participants by default (Alice, Bob, Charlie, Diana, Ethan, Fiona, George, Hannah, Ian, Jane, Kevin, Laura)
2. Press the **SPIN** button to start the wheel spinning
3. The wheel rotates multiple times with a smooth deceleration
4. After stopping, a winner dialog appears showing who won
5. Click **SPIN AGAIN** to dismiss the dialog and spin again

## Customization

To modify the participants, edit the `participants` list in `lib/main.dart`:

```dart
final List<String> participants = [
  'Your Name 1',
  'Your Name 2',
  'Your Name 3',
  // Add more names...
];
```

## Running the App

```bash
# Get dependencies
flutter pub get

# Run on macOS
flutter run -d macos

# Run on Chrome
flutter run -d chrome

# Run on mobile (with device/emulator connected)
flutter run
```

## Technical Details

- **Animation**: Uses `AnimationController` with `CurvedAnimation` for smooth spinning
- **Custom Painting**: Wheel segments and pointer are drawn using `CustomPainter`
- **Random Selection**: Uses Dart's `Random` class for fair winner selection
- **State Management**: Simple `StatefulWidget` with `setState`

## Project Structure

```
lib/
  └── main.dart          # Main application file with all components
      ├── MyApp          # Root application widget
      ├── SpinnerWheelPage   # Main page with spinner
      ├── SpinnerWheel   # Custom wheel widget
      ├── WheelBackgroundPainter   # Custom painter for wheel
      └── TrianglePainter   # Custom painter for pointer
```

## Design

The design is based on a modern, clean aesthetic with:
- Circular wheel with radial segment dividers
- Top-mounted pointer (triangle + circle)
- Yellow primary color (#F2F20D)
- Light background (#F8F8F5) / Dark background (#222210)
- Smooth shadows and elevation

## License

This project is open source and available for use in your own projects.

