import FirebaseStorage
import UIKit
import FirebaseFirestore
import FirebaseAuth

class ReportStatusViewController: UIViewController,
                                  CameraViewControllerDelegate {
    
    //the court selected on the court detail screen
    var court: Court!
    //default status
    private var selectedStatus = "Open"
    //stores the photo returned by the Camera screen
    private var selectedPhoto: UIImage?
    private let db = Firestore.firestore()
    
    @IBOutlet weak var courtNameLabel: UILabel!
    
    @IBOutlet weak var openButton: UIButton!
    @IBOutlet weak var someSpaceButton: UIButton!
    @IBOutlet weak var fullButton: UIButton!
    
    @IBOutlet weak var hoopsOpenLabel: UILabel!
    @IBOutlet weak var hoopsStepper: UIStepper!
    
    @IBOutlet weak var addPhotoButton: UIButton!
    @IBOutlet weak var postReportButton: UIButton!
    
    @IBOutlet weak var selectedPhotoImageView: UIImageView!
    
    override func viewDidLoad() {
        super.viewDidLoad()

        courtNameLabel.text = court.name
        //the stepper cannot be bigger than the court's hoop count
        hoopsStepper.minimumValue = 0
        hoopsStepper.maximumValue = Double(court.hoops)
        hoopsStepper.stepValue = 1
        hoopsStepper.value = 0
        //hide the photo preview until the user selects an image
        selectedPhotoImageView.contentMode = .scaleAspectFit
        selectedPhotoImageView.clipsToBounds = true
        selectedPhotoImageView.isHidden = true

        updateHoopsLabel()
        selectStatus("Open")
        
    }
    
    private func updateHoopsLabel() {
        let openHoops = Int(hoopsStepper.value)
        hoopsOpenLabel.text = "\(openHoops) hoops open"
    }
    
    private func selectStatus(_ status: String) {
        selectedStatus = status

        let buttons = [openButton, someSpaceButton, fullButton]

        //reset buttons
        for optionalButton in buttons {
            guard let button = optionalButton else {
                continue
            }
            var configuration = button.configuration
            configuration?.background.backgroundColor = UIColor.systemGray6
            configuration?.baseForegroundColor = UIColor.label
            button.configuration = configuration
        }
        var selectedButton: UIButton?
        if status == "Open" {
            selectedButton = openButton
        } else if status == "Some Space" {
            selectedButton = someSpaceButton
        } else if status == "Full" {
            selectedButton = fullButton
        }
        //highlight the selected status
        if let selectedButton = selectedButton {
            var configuration = selectedButton.configuration
            configuration?.background.backgroundColor = UIColor.primaryButtons
            configuration?.baseForegroundColor = UIColor.white
            selectedButton.configuration = configuration
        }
    }
    
    @IBAction func statusButtonTapped(_ sender: UIButton) {
        if sender === openButton {
            selectStatus("Open")
        } else if sender === someSpaceButton {
            selectStatus("Some Space")
        } else if sender === fullButton {
            selectStatus("Full")
        }
    }
    
    @IBAction func hoopsStepperChanged(_ sender: UIStepper) {
        updateHoopsLabel()
    }
    
    @IBAction func postReportTapped(_ sender: UIButton) {
        guard let userID = Auth.auth().currentUser?.uid else {
            showSimpleAlert(
                on: self,
                title: "Unable to Post",
                message: "You must be logged in to submit a report."
            )
            return
        }
        guard !court.documentID.isEmpty else {
            showSimpleAlert(
                on: self,
                title: "Unable to Post",
                message: "This court is missing its ID."
            )
            return
        }
        let openHoops = Int(hoopsStepper.value)
        //prevent combinations such as full with open hoops
        if selectedStatus == "Full" && openHoops != 0 {
            showSimpleAlert(
                on: self,
                title: "Invalid Report",
                message: "A full court cannot have open hoops."
            )
            return
        }

        let courtReference = db.collection("courts").document(court.documentID)
        let userReportReference = db.collection("users").document(userID)
                .collection("reports")
                .document()
        let reportReference = courtReference.collection("reports").document()
        
        postReportButton.isEnabled = false
        
        if let selectedPhoto = selectedPhoto,
           let photoData = selectedPhoto.jpegData(compressionQuality: 0.5) {
            
            let storageReference = Storage.storage().reference()
                .child("reportImages")
                .child(userID)
                .child("\(reportReference.documentID).jpg")
            
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            
            storageReference.putData(photoData, metadata: metadata) { metadata, error in
                if let error = error {
                    self.postReportButton.isEnabled = true
                    showSimpleAlert(on: self, title: "Photo Not Uploaded", message: error.localizedDescription)
                    return
                }
                
                storageReference.downloadURL { url, error in
                    if let error = error {
                        self.postReportButton.isEnabled = true
                        showSimpleAlert(on: self, title: "Photo Not Uploaded", message: error.localizedDescription)
                        return
                    }
                    
                    self.saveReport(
                        openHoops: openHoops,
                        photoURL: url?.absoluteString,
                        courtReference: courtReference,
                        userReportReference: userReportReference,
                        reportReference: reportReference
                    )
                }
            }
        } else {
            saveReport(
                openHoops: openHoops,
                photoURL: nil,
                courtReference: courtReference,
                userReportReference: userReportReference,
                reportReference: reportReference
            )
        }
    }
    
    //saves the report after the optional photo is uploaded
    private func saveReport(
        openHoops: Int,
        photoURL: String?,
        courtReference: DocumentReference,
        userReportReference: DocumentReference,
        reportReference: DocumentReference
    ) {
        //save the report and update the current court summary together
        let batch = db.batch()
        
        var reportData: [String: Any] = [
            "status": selectedStatus,
            "openHoops": openHoops,
            "reportedBy": "Anonymous",
            "createdAt": FieldValue.serverTimestamp()
        ]
        
        if let photoURL = photoURL {
            reportData["photoURL"] = photoURL
        }

        batch.setData(reportData, forDocument: reportReference)

        batch.updateData([
            "status": selectedStatus,
            "openHoops": openHoops,
            "lastReport": FieldValue.serverTimestamp()
        ], forDocument: courtReference)
        
        var userReportData: [String: Any] = [
            "courtID": court.documentID,
            "courtName": court.name,
            "status": selectedStatus,
            "openHoops": openHoops,
            "createdAt": FieldValue.serverTimestamp()
        ]
        
        if let photoURL = photoURL {
            userReportData["photoURL"] = photoURL
        }
        
        batch.setData(userReportData, forDocument: userReportReference)

        batch.commit { error in
            self.postReportButton.isEnabled = true

            if let error = error {
                showSimpleAlert(on: self, title: "Report Not Posted", message: error.localizedDescription)
                return
            }

            // update the local court
            self.court.status = self.selectedStatus
            self.court.lastReport = Date()

            self.dismiss(animated: true)
        }
    }
        
    @IBAction func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }
    
    override func prepare(for segue: UIStoryboardSegue,sender: Any?) {
        if segue.identifier == "showCamera",
           let cameraVC =
                segue.destination as? CameraViewController {
            //controller gets chosen image
            cameraVC.delegate = self
        }
    }
    
    //called after photo is confirmed
    func photoSelected(image: UIImage) {
        selectedPhoto = image
        selectedPhotoImageView.image = image
        selectedPhotoImageView.isHidden = false
    }
}
