"
I am the end of an agent image that quit by itself while no operation stopped it: the Quit of its GT window, or a snapshot-and-quit sent by the agent.

The agent image writes the state quitting into its status file when it shuts down; when that status names the ended image process, the monitor makes me instead of a {{gtClass:GtLImageCrash}} ({{gtMethod:GtLWorkSessionImageController>>#noteCrashAt:after:}}). The Stopped row shows my reason until the next start, and the journal keeps one quitByItself line.
"
Class {
	#name : 'GtLImageQuit',
	#superclass : 'Object',
	#instVars : [
		'identity',
		'noticedAt'
	],
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'instance creation' }
GtLImageQuit class >> of: anIdentity at: aTime [
	^ self new setIdentity: anIdentity noticedAt: aTime
]

{ #category : 'converting' }
GtLImageQuit >> asJournalDictionary [
	^ OrderedDictionary new
		at: 'summary' put: self reason;
		at: 'image' put: identity printString;
		yourself
]

{ #category : 'views' }
GtLImageQuit >> gtQuitFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Quit';
		priority: 10;
		question: 'Which image process quit by itself, and when did the monitor notice it?';
		items: [ {'Image process' -> identity printString.
				'Noticed at' -> noticedAt printString.
				'Reason' -> self reason} ];
		column: 'What'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'accessing' }
GtLImageQuit >> identity [
	^ identity
]

{ #category : 'testing' }
GtLImageQuit >> isCrash [
	^ false
]

{ #category : 'testing' }
GtLImageQuit >> isOf: anIdentity [
	^ identity notNil and: [ identity isSameProcessAs: anIdentity ]
]

{ #category : 'accessing' }
GtLImageQuit >> journalEvent [
	^ 'quitByItself'
]

{ #category : 'accessing' }
GtLImageQuit >> noticedAt [
	^ noticedAt
]

{ #category : 'printing' }
GtLImageQuit >> printOn: aStream [
	aStream
		nextPutAll: 'quit of ';
		print: identity
]

{ #category : 'accessing' }
GtLImageQuit >> reason [
	^ 'the image quit by itself'
]

{ #category : 'initialization' }
GtLImageQuit >> setIdentity: anIdentity noticedAt: aTime [
	identity := anIdentity.
	noticedAt := aTime
]
