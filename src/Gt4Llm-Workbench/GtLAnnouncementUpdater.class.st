"
I am Brick's element updater that follows announcers: an element of the workbench updates in the UI process when the object it shows announces a change.

An element holds me with the selector it updates by ({{gtMethod:BrElementUpdater>>#element:selector:}}) and tells me what to follow with {{gtMethod:GtLAnnouncementUpdater>>#follow:on:}} (a work session's {{gtClass:GtLWorkSessionChanged}}, the change of a last answer, {{gtClass:GtLLastAnswerChanged}}), which stops following what I followed before; {{gtMethod:GtLAnnouncementUpdater>>#alsoFollow:on:}} adds a second announcer. The monitor announces often and from its own process: however many announcements come, at most one update waits, and an element that is not shown runs it once it is shown again (Brick's rule). The subscriptions are weak and the element holds me, so an element that is gone stops following.
"
Class {
	#name : 'GtLAnnouncementUpdater',
	#superclass : 'BrElementUpdater',
	#instVars : [
		'followedAnnouncers'
	],
	#category : 'Gt4Llm-Workbench-UI',
	#package : 'Gt4Llm-Workbench',
	#tag : 'UI'
}

{ #category : 'following' }
GtLAnnouncementUpdater >> alsoFollow: anAnnouncer on: anAnnouncementClass [
	followedAnnouncers := followedAnnouncers copyWith: anAnnouncer.
	anAnnouncer weak
		when: anAnnouncementClass
		send: #requestUpdate
		to: self
]

{ #category : 'following' }
GtLAnnouncementUpdater >> follow: anAnnouncer on: anAnnouncementClass [
	"Updates the element after anAnnouncer announced an anAnnouncementClass; stops following what I followed before."

	self stopFollowing.
	self alsoFollow: anAnnouncer on: anAnnouncementClass
]

{ #category : 'accessing' }
GtLAnnouncementUpdater >> followedAnnouncers [
	^ followedAnnouncers
]

{ #category : 'initialization' }
GtLAnnouncementUpdater >> initialize [
	super initialize.
	followedAnnouncers := #()
]

{ #category : 'following' }
GtLAnnouncementUpdater >> stopFollowing [
	followedAnnouncers do: [ :each | each unsubscribe: self ].
	followedAnnouncers := #()
]
