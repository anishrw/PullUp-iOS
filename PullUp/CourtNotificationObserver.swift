//
//  CourtNotificationObserver.swift
//  Final Project: PullUp
//  CS371L
//  Created by Ryan Virkar on 7/27/26.
//

import Foundation
import FirebaseCore
import FirebaseFirestore
import FirebaseAuth
import UserNotifications

class CourtNotificationObserver {
    // Create a Notification Observer that can be accessed across views
    static let shared = CourtNotificationObserver()
    
    private var listeners: [ListenerRegistration] = []
    private var userId: String?
    
    private var db = Firestore.firestore()
    
    func startListening() {
        guard let userId = Auth.auth().currentUser?.uid else {
            return
        }
        
        // Get a list of the savedCourt documents
        db.collection("users").document(userId).collection("savedCourts").order(by: "createdAt", descending: true).getDocuments() { (querySnapshot, error) in
            if let error = error {
                print("Error getting documents: \(error)")
            } else {
                for document in querySnapshot?.documents ?? [] {
                    // Create listener to observe Firestore changes
                    let listener = self.db.collection("courts")
                        .document(document.documentID)
                        .addSnapshotListener { snapshot, error in
                            guard let data = snapshot?.data() else { return }
                            
                            let status = data["status"] as? String ?? ""
                            let courtName = data["name"] as? String ?? ""
                            
                            // Send notification if the status is open
                            if status == "Open"{
                                let content = UNMutableNotificationContent()
                                content.title = "Court Opened!"
                                content.body = "\(courtName) is now open!!"
                                
                                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
                                
                                let request = UNNotificationRequest(identifier: "Court-\(document.documentID)", content: content, trigger: trigger)
                                UNUserNotificationCenter.current().add(request)
                            }
                        }
                    self.listeners.append(listener)
                }
            }
        }
    }
    // This function adds a listener if a new saved court is added after start listening is called
    func addListener(for savedCourtId: String) {
        let listener = db.collection("courts")
            .document(savedCourtId)
            .addSnapshotListener { snapshot, error in
                guard let data = snapshot?.data() else { return }
                
                let status = data["status"] as? String ?? ""
                let courtName = data["name"] as? String ?? ""
                
                if status == "Open"{
                    let content = UNMutableNotificationContent()
                    content.title = "Court Opened!"
                    content.body = "\(courtName) is now open!!"
                    
                    let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
                    
                    let request = UNNotificationRequest(identifier: "MyCourtNotification", content: content, trigger: trigger)
                    UNUserNotificationCenter.current().add(request)
                }
            }
        listeners.append(listener)
    }

    // Remove all listeners 
    func stopListening() {
        for listener in listeners {
            listener.remove()
        }
        listeners.removeAll()
    }
}
