import UIKit

//camera can send selected image back to report status
protocol CameraViewControllerDelegate {
    func photoSelected(image: UIImage)
}

class CameraViewController: UIViewController,
                            UIImagePickerControllerDelegate,
                            UINavigationControllerDelegate {
    
    //report status screen is this delegate
    var delegate: CameraViewControllerDelegate?

    //stores photo until user wants to use
    private var selectedPhoto: UIImage?

    @IBOutlet weak var cameraPreview: UIView!
    @IBOutlet weak var capturedPhotoPreview: UIImageView!
    @IBOutlet weak var usePhotoButton: UIButton!


    override func viewDidLoad() {
        super.viewDidLoad()

        //original camera placeholder
        cameraPreview.backgroundColor = UIColor.black

        //show entire photo without crop
        capturedPhotoPreview.contentMode = .scaleAspectFit
        capturedPhotoPreview.isHidden = true
        //photo needs to be selected first
        usePhotoButton.isEnabled = false
    }

    @IBAction func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction func captureTapped(_ sender: UIButton) {
        let alert = UIAlertController(
            title: "Add Photo",
            message: "Please choose how you would like to add a photo.",
            preferredStyle: .actionSheet
        )

        //adds camera choice when it is avaliable
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            let cameraAction = UIAlertAction(title: "Take Photo",style: .default) { action in
                self.openImagePicker(sourceType: .camera)
            }

            alert.addAction(cameraAction)
        }

        //add the photo library choice when it is available
        if UIImagePickerController.isSourceTypeAvailable(.photoLibrary) {
            let libraryAction = UIAlertAction(
                title: "Upload from Photo Library",
                style: .default
            ) { action in
                self.openImagePicker(sourceType: .photoLibrary)
            }

            alert.addAction(libraryAction)
        }
        let cancelAction = UIAlertAction(title: "Cancel", style: .cancel)
        alert.addAction(cancelAction)
        present(alert, animated: true)
    }
    
    //open either the camera or photo library
    private func openImagePicker(sourceType: UIImagePickerController.SourceType) {
        guard UIImagePickerController.isSourceTypeAvailable(sourceType) else {
            showCameraAlert(
                title: "Unavailable",
                message: "This option is not available."
            )
            return
        }
        let imagePicker = UIImagePickerController()
        imagePicker.delegate = self
        imagePicker.sourceType = sourceType
        imagePicker.allowsEditing = false
        present(imagePicker, animated: true)
    }

    @IBAction func usePhotoTapped(_ sender: UIButton) {
        guard let selectedPhoto = selectedPhoto else {
            return
        }
        //send pic back to report status
        delegate?.photoSelected(image: selectedPhoto)
        dismiss(animated: true)
    }
    
    
    func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info:
            [UIImagePickerController.InfoKey: Any]
    ) {
        guard let image = info[.originalImage] as? UIImage else {
            picker.dismiss(animated: true)
            return
        }

        //save & display
        selectedPhoto = image
        capturedPhotoPreview.image = image
        capturedPhotoPreview.isHidden = false

        //user can confirm pic
        usePhotoButton.isEnabled = true
        picker.dismiss(animated: true)
    }

    func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
        picker.dismiss(animated: true)
    }

    //error message for unaviable options
    private func showCameraAlert(title: String, message: String) {
        let alert = UIAlertController(
            title: title,
            message: message,
            preferredStyle: .alert
        )
        let okayAction = UIAlertAction(title: "OK", style: .default)
        alert.addAction(okayAction)
        present(alert, animated: true)
    }
}
