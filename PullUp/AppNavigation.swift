import UIKit

func showScreen(from currentScreen: UIViewController, screenID: String) {
    let storyboard = currentScreen.storyboard

    if let nextScreen = storyboard?.instantiateViewController(
        withIdentifier: screenID
    ) {
        currentScreen.navigationController?.pushViewController(
            nextScreen,
            animated: true
        )
    }
}

func makeScreenRoot(from currentScreen: UIViewController, screenID: String) {
    let storyboard = currentScreen.storyboard

    if let nextScreen = storyboard?.instantiateViewController(
        withIdentifier: screenID
    ) {
        currentScreen.navigationController?.setViewControllers(
            [nextScreen],
            animated: true
        )
    }
}

func showSimpleAlert(
    on screen: UIViewController,
    title: String,
    message: String
) {
    let alert = UIAlertController(
        title: title,
        message: message,
        preferredStyle: .alert
    )

    let okAction = UIAlertAction(
        title: "OK",
        style: .default
    )

    alert.addAction(okAction)
    screen.present(alert, animated: true)
}
