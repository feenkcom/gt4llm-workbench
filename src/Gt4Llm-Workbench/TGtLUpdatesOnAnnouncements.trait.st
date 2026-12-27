"
I make an element of the workbench update in the UI process when the object it shows announces a change.

An element follows one announcer with {{gtMethod:TGtLUpdatesOnAnnouncements>>#follow:on:}} (a work session's {{gtClass:GtLWorkSessionChanged}}, a chat's {{gtClass:GtLConversationChatChanged}}) and implements {{gtMethod:TGtLUpdatesOnAnnouncements>>#updateFor:}}, which gets the aspects (symbols) of the announcements since its last update. The work session monitor announces often and from its own process, so at most one update waits in the UI process however many announcements come before it runs ({{gtMethod:TGtLUpdatesOnAnnouncements>>#queueUpdateFor:}}); an element that is not shown keeps only that one. The subscription is weak, so an element that is gone stops following.

An element that uses me sends initializePendingUpdates in its initialize, before it follows anything.
"
Trait {
	#name : 'TGtLUpdatesOnAnnouncements',
	#instVars : [
		'followedAnnouncer',
		'pendingAspects',
		'pendingMutex'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> follow: anAnnouncer on: anAnnouncementClass [
	"Updates (updateFor:) in the UI process after anAnnouncer announced an anAnnouncementClass, which has an aspect; it stops following the announcer it followed before. The subscription is weak: an element that is gone stops following."

	followedAnnouncer ifNotNil: [ followedAnnouncer unsubscribe: self ].
	followedAnnouncer := anAnnouncer.
	anAnnouncer weak
		when: anAnnouncementClass
		send: #onFollowedAnnouncement:
		to: self
]

{ #category : 'accessing' }
TGtLUpdatesOnAnnouncements >> hasPendingUpdate [
	^ pendingAspects notNil
]

{ #category : 'initialization' }
TGtLUpdatesOnAnnouncements >> initializePendingUpdates [
	"Called by the initialize of each element that uses me, before it follows an announcer: the monitor and the UI process may queue an update at the same time, so the lock exists before either."

	pendingMutex := Mutex new
]

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> onFollowedAnnouncement: anAnnouncement [
	self queueUpdateFor: anAnnouncement aspect
]

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> onWorkSessionChanged: anAnnouncement [
	"An element opened before a code load may still be subscribed with this selector, which the elements that use me no longer use, to a work session's or the workbench's announcer (a work session change, an activation, a deactivation): it stops following the workbench and its work sessions, so that the announcers' other subscribers and the monitor go on; reopening the tab shows it again."

	| aWorkbench |
	aWorkbench := anAnnouncement workbench.
	aWorkbench announcer unsubscribe: self.
	aWorkbench workSessions do: [ :each | each announcer unsubscribe: self ]
]

{ #category : 'private' }
TGtLUpdatesOnAnnouncements >> pendingMutex [
	"An element made before a code load that added me has no lock yet (initializePendingUpdates did not run for it): it gets one at its first update."

	^ pendingMutex ifNil: [ pendingMutex := Mutex new ]
]

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> queueUpdateFor: anAspect [
	"At most one update waits in the UI process, whatever the number of announcements before it runs; it gets all of their aspects. An element that is not shown keeps only that one."

	| isQueued |
	self pendingMutex
		critical: [ isQueued := pendingAspects notNil.
			(pendingAspects ifNil: [ pendingAspects := Set new ]) add: anAspect ].
	isQueued
		ifFalse: [ BlTaskAction enqueueElement: self action: [ self runPendingUpdate ] ]
]

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> runPendingUpdate [
	| theAspects |
	self pendingMutex
		critical: [ theAspects := pendingAspects.
			pendingAspects := nil ].
	theAspects ifNotNil: [ self updateFor: theAspects ]
]

{ #category : 'updating' }
TGtLUpdatesOnAnnouncements >> updateFor: theAspects [
	"What the element does in the UI process after the announcements of theAspects (a Set of Symbols)."

	^ self explicitRequirement
]
