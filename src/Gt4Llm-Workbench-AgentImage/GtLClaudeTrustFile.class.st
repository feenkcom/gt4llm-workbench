"
I am Claude Code's .claude.json as far as trusting a folder goes: the key `projects.<folder>.hasTrustDialogAccepted`.

Claude Code starts without asking in a folder it trusts. {{gtMethod:GtLClaudeTrustFile>>#trustKey:}} sets that key, and {{gtMethod:GtLClaudeTrustFile>>#untrustKey:}} removes the folder's whole entry, since Claude Code adds keys of its own to it after the first run; every other key of the file, and the order of the keys, stay. The key of a folder is the path as Claude Code writes it on the host (the workbench image's agent kind computes it: {{gtMethod:GtLAgentKind>>#trustKeyOf:in:}}). Which .claude.json it is depends on the Claude setup (inside CLAUDE_CONFIG_DIR when that is set, else in the agent's home): the one who makes me gives me the file.

Claude Code rewrites the file while it runs, so I write only when the file is unchanged since I read it (its size and modification time), atomically ({{gtClass:GtLAtomicFile}}); otherwise I read it again and retry, and fail after three tries.
"
Class {
	#name : 'GtLClaudeTrustFile',
	#superclass : 'Object',
	#instVars : [
		'file'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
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
					ifTrue: [ GtLCanonicalJson readFile: file ]
					ifFalse: [ OrderedDictionary new ].
			aMessage := aBlock
					value: (aDictionary at: 'projects' ifAbsentPut: [ OrderedDictionary new ]).
			aMessage ifNil: [ ^ aString ].
			aStamp = self stamp
				ifTrue: [ GtLCanonicalJson writeInGivenOrder: aDictionary toFile: file.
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
	^ (GtLCanonicalJson readFile: file)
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
	"aKey is a folder's key as Claude writes it on the host (GtLAgentKind>>#trustKeyOf:in:)."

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
