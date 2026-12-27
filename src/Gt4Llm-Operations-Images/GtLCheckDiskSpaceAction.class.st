"
I am the guard of a plan that needs room on a volume: I fail when there is too little, and change nothing.

I fail when the volume of my folder, or of its nearest existing parent, has fewer free bytes than my bytes ({{gtMethod:GtLHost>>#freeBytesAt:}}); my purpose says in the failure what needs the room. The same text can be a form's problem before anything is planned ({{gtMethod:GtLCheckDiskSpaceAction class>>#problemOf:needed:under:purpose:}}).
"
Class {
	#name : 'GtLCheckDiskSpaceAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Images-Installations',
	#package : 'Gt4Llm-Operations-Images',
	#tag : 'Installations'
}

{ #category : 'instance creation' }
GtLCheckDiskSpaceAction class >> folder: aLocation bytes: anInteger purpose: aString [
	^ self with: {#folder -> aLocation. #bytes -> anInteger. #purpose -> aString} asDictionary
]

{ #category : 'accessing' }
GtLCheckDiskSpaceAction class >> hostIntent [
	"The room is measured by a command of the host (GtLFileService>>#freeBytesAt:)."

	^ #runCommand
]

{ #category : 'declaring' }
GtLCheckDiskSpaceAction class >> jsonType [
	^ 'host.checkDiskSpace'
]

{ #category : 'declaring' }
GtLCheckDiskSpaceAction class >> parameters [
	^ {GtLParameter named: #folder kind: #location.
		GtLParameter named: #bytes kind: #integer.
		GtLParameter named: #purpose kind: #string}
]

{ #category : 'accessing' }
GtLCheckDiskSpaceAction class >> problemOf: aFreeCount needed: aNeededCount under: aFolder purpose: aString [
	"The failure's text, also a form's problem before anything is planned."

	^ 'not enough disk space' , (aString ifNil: [ '' ] ifNotNil: [ ' for ' , aString ]) , ': '
		, (aFreeCount / 1048576) rounded printString , ' MB free under ' , aFolder fullName , ', '
		, (aNeededCount / 1048576) rounded printString , ' MB needed'
]

{ #category : 'accessing' }
GtLCheckDiskSpaceAction >> intent [
	^ 'refuses when the volume has too little free space; changes nothing'
]

{ #category : 'accessing' }
GtLCheckDiskSpaceAction >> label [
	^ 'Check disk space'
]

{ #category : 'running' }
GtLCheckDiskSpaceAction >> performIn: aStep [
	| aFolder aFreeCount |
	aFolder := aStep fileAt: (self at: #folder).
	aFreeCount := aStep host freeBytesAt: aFolder.
	aFreeCount >= (self at: #bytes)
		ifFalse: [ ^ aStep
				failWith: (self class
						problemOf: aFreeCount
						needed: (self at: #bytes)
						under: aFolder
						purpose: (self at: #purpose)) ].
	aStep message: (aFreeCount / 1073741824) rounded printString , ' GB free'
]
