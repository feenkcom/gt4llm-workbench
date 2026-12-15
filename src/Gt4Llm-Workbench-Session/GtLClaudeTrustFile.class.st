"
I mark an agent folder as trusted in Claude Code's .claude.json (projects[<folder>].hasTrustDialogAccepted), so that Claude Code starts in it without asking, and remove the folder's entry when it is no longer trusted; the Claude setup says which .claude.json that is (in CLAUDE_CONFIG_DIR when that is set, else in the agent home). Trusting changes only that key: the other keys and their order stay. The file is written to a temporary name and renamed, and when Claude Code rewrote it meanwhile I read it again and retry.
"
Class {
	#name : 'GtLClaudeTrustFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-Session-Agent',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeTrustFile class >> on: aFile [
	^ self new setFile: aFile
]

{ #category : 'changing' }
GtLClaudeTrustFile >> change: aBlock ifUnchanged: aString [
	"Claude rewrites the file concurrently: re-read and retry when it changed while we edited it."

	3
		timesRepeat: [ | aStamp aDictionary aMessage |
			aStamp := self stamp.
			aDictionary := file exists
					ifTrue: [ (GtLAtomicFile on: file) readJson ]
					ifFalse: [ OrderedDictionary new ].
			aMessage := aBlock
					value: (aDictionary at: 'projects' ifAbsentPut: [ OrderedDictionary new ]).
			aMessage ifNil: [ ^ aString ].
			aStamp = self stamp
				ifTrue: [ (GtLAtomicFile on: file) writeJson: aDictionary.
					^ aMessage ] ].
	self error: file fullName , ' kept changing; the trust entry was not updated'
]

{ #category : 'accessing' }
GtLClaudeTrustFile >> file [
	^ file
]

{ #category : 'testing' }
GtLClaudeTrustFile >> isTrusted: aFolder [
	^ ((self projects at: aFolder fullName ifAbsent: [ nil ])
		ifNotNil: [ :anEntry | anEntry at: 'hasTrustDialogAccepted' ifAbsent: [ false ] ])
		= true
]

{ #category : 'accessing' }
GtLClaudeTrustFile >> projects [
	file exists ifFalse: [ ^ OrderedDictionary new ].
	^ (GtLAtomicFile on: file) readJson
		at: 'projects'
		ifAbsent: [ OrderedDictionary new ]
]

{ #category : 'initialization' }
GtLClaudeTrustFile >> setFile: aFile [
	file := aFile
]

{ #category : 'private' }
GtLClaudeTrustFile >> stamp [
	file exists ifFalse: [ ^ nil ].
	^ file size -> file modificationTime
]

{ #category : 'changing' }
GtLClaudeTrustFile >> trust: aFolder [
	^ self trustKey: aFolder fullName
]

{ #category : 'changing' }
GtLClaudeTrustFile >> trustKey: aKey [
	"aKey is a folder's key as Claude writes it on the platform (GtLPlatform>>claudeTrustKeyFor:)."

	^ self
		change: [ :theProjects | 
			((theProjects at: aKey ifAbsentPut: [ OrderedDictionary new ])
				at: 'hasTrustDialogAccepted'
				ifAbsent: [ false ]) = true
				ifTrue: [ nil ]
				ifFalse: [ (theProjects at: aKey) at: 'hasTrustDialogAccepted' put: true.
					'trusted' ] ]
		ifUnchanged: 'already trusted'
]

{ #category : 'changing' }
GtLClaudeTrustFile >> untrust: aFolder [
	^ self untrustKey: aFolder fullName
]

{ #category : 'changing' }
GtLClaudeTrustFile >> untrustKey: aKey [
	"Removes the whole project entry: it belongs to a workbench folder, and Claude adds its own keys to it after the first run."

	^ self
		change: [ :theProjects | (theProjects removeKey: aKey ifAbsent: [ nil ]) ifNotNil: [ 'trust removed' ] ]
		ifUnchanged: 'no trust entry'
]
