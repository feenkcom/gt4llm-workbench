"
I am where the startups of agent images are kept: the startup of each VM session and session folder, and the current one.

I keep the id of each startup operation by the key `<VM session>|<folder>` ({{gtMethod:GtLStartupScope>>#startupAt:}}), so that {{gtMethod:GtLAgentImageStartup>>#runOnce}} runs a startup once, and the current startup ({{gtMethod:GtLStartupScope>>#current}}), which the workbench image's sources reach as {{gtMethod:GtLAgentImageStartup class>>#current}}. When a startup is noted, I forget those of other VM sessions: an image saved and started again keeps only the startups of its new VM session.

The image's own scope is on the class side of {{gtClass:GtLAgentImageStartup}} ({{gtMethod:GtLAgentImageStartup class>>#scope}}). An example, or an image started by fake processes, gives its run a scope of its own ({{gtMethod:GtLAgentImageStartup>>#scope:}}), so it never replaces or stops the startup of the image it runs in.
"
Class {
	#name : 'GtLStartupScope',
	#superclass : 'Object',
	#instVars : [
		'startups',
		'current'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'accessing' }
GtLStartupScope >> current [
	^ current
]

{ #category : 'accessing' }
GtLStartupScope >> current: anAgentImageStartup [
	current := anAgentImageStartup
]

{ #category : 'gt-extensions' }
GtLStartupScope >> gtStartupsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Startups';
		priority: 10;
		question: 'Which startup ran in each VM session and session folder, and which one is current?';
		items: [ (self startups associations asSortedCollection: [ :a :b | a key <= b key ])
				asArray ];
		column: 'VM session | folder' text: [ :each | each key ];
		column: 'Operation' text: [ :each | each value ];
		column: 'Current'
			text: [ :each | 
				(current notNil
					and: [ current operation notNil and: [ current operation id = each value ] ])
					ifTrue: [ 'current' ]
					ifFalse: [ '' ] ]
			width: 70
]

{ #category : 'adding' }
GtLStartupScope >> note: anOperationId at: aKey ofVmSession: aVmSessionId [
	"Keeps the startup of a VM session and folder, and forgets those of other VM sessions: an image saved and started again needs only its own."

	| aPrefix |
	aPrefix := aVmSessionId , '|'.
	startups := Dictionary
			newFrom: (self startups associations select: [ :each | each key beginsWith: aPrefix ]).
	startups at: aKey put: anOperationId
]

{ #category : 'accessing' }
GtLStartupScope >> startupAt: aKey [
	^ self startups at: aKey ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLStartupScope >> startups [
	"The id of the startup operation of each VM session and session folder, by the key <VM session>|<folder>."

	^ startups ifNil: [ startups := Dictionary new ]
]
