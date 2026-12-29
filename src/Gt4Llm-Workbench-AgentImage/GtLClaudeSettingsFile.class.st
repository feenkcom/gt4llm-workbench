"
I am one JSON settings file of an agent folder while one writer changes it: .claude/settings.local.json, .claude/settings.json or .mcp.json.

I read the file's JSON once, put and remove only the keys and list elements the writer's record says it owns ({{gtMethod:GtLClaudeSettingsFile>>#put:}}, {{gtMethod:GtLClaudeSettingsFile>>#putList:restoringRemoved:}}, {{gtMethod:GtLClaudeSettingsFile>>#removeOwnedKeysExcept:}}), and {{gtMethod:GtLClaudeSettingsFile>>#save}} writes the file only when it changed. Every other key is the user's or another writer's and stays as it is. {{gtClass:GtLClaudeFolderSettings}} makes me and decides what I put.

Rules:
- A file that is not a JSON object is refused with the reason, never replaced.
- A file a writer of the folder created goes when it ends empty; one no writer created never goes.
- Whether the user changed or removed a key the writer owns is told by the digest of the value written ({{gtMethod:GtLClaudeSettingsFile>>#ownsUnchanged:}}); a key the user changed is the user's.
"
Class {
	#name : 'GtLClaudeSettingsFile',
	#superclass : 'Object',
	#instVars : [
		'agentFolder',
		'path',
		'json',
		'isChanged'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeSettingsFile class >> on: anAgentFolder path: aRelativePath [
	^ self new setAgentFolder: anAgentFolder path: aRelativePath
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> canHold: anEntry [
	^ anEntry canBePutInto: json
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> canHoldList: aListEntry [
	"Every parent on the key path is a dictionary, and the key holds a list or nothing."

	(aListEntry canBePutInto: json) ifFalse: [ ^ false ].
	^ (self valueOf: aListEntry)
		ifNil: [ true ]
		ifNotNil: [ :aValue | aValue isArray ]
]

{ #category : 'private' }
GtLClaudeSettingsFile >> digestsOfListAt: anEntry [
	^ ((self valueOf: anEntry) ifNil: [ #() ])
		collect: [ :each | GtLClaudeSettingsEntry digestOf: each ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> entryOfRecord: aRecord [
	"The key the record is about, without a value: what is needed to read or remove it."

	^ GtLClaudeSettingsEntry
		inFile: path
		keys: (aRecord at: 'keys')
		value: nil
		from: 'the workbench'
]

{ #category : 'accessing' }
GtLClaudeSettingsFile >> file [
	^ agentFolder directory resolveString: path
]

{ #category : 'accessing' }
GtLClaudeSettingsFile >> fileName [
	^ (path substrings: '/') last
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> hasRemovedElementsOf: aListEntry [
	"An element of the entry the workbench added is no longer in the list."

	| thePresent |
	thePresent := self digestsOfListAt: aListEntry.
	^ (self ownedDigestsOf: aListEntry)
		anySatisfy: [ :each | 
			(thePresent includes: each) not
				and: [ aListEntry elementDigests includes: each ] ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> isChangedByTheUser: anEntry [
	^ (self owns: anEntry)
		and: [ (self valueOf: anEntry) notNil and: [ (self ownsUnchanged: anEntry) not ] ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> isRemovedByTheUser: anEntry [
	^ (self owns: anEntry) and: [ (self valueOf: anEntry) isNil ]
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> listEntryOfRecord: aRecord [
	^ GtLClaudeSettingsListEntry
		inFile: path
		keys: (aRecord at: 'keys')
		value: #()
		from: 'the workbench'
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> listRecords [
	"Key text -> the key path and the digests of the elements the workbench added to the list there, as the folder's manifest keeps them; reading them changes nothing."

	^ agentFolder listElements at: path ifAbsent: [ OrderedDictionary new ]
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> listRecordsForWriting [
	^ agentFolder listElementsForWriting
		at: path
		ifAbsentPut: [ OrderedDictionary new ]
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> ownedDigestsOf: aListEntry [
	^ (self listRecords at: aListEntry keyText ifAbsent: [ ^ #() ])
		at: 'digests'
		ifAbsent: [ #() ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> owns: anEntry [
	^ (self recordOf: anEntry) notNil
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> ownsUnchanged: anEntry [
	"The workbench wrote the key and the file still holds what it wrote."

	| aCurrent |
	aCurrent := self valueOf: anEntry.
	aCurrent ifNil: [ ^ false ].
	^ (self recordOf: anEntry)
		ifNil: [ false ]
		ifNotNil: [ :aRecord | (GtLClaudeSettingsEntry digestOf: aCurrent) = (aRecord at: 'digest') ]
]

{ #category : 'accessing' }
GtLClaudeSettingsFile >> path [
	^ path
]

{ #category : 'printing' }
GtLClaudeSettingsFile >> printOn: aStream [
	aStream
		nextPutAll: 'Claude settings ';
		nextPutAll: path
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> put: anEntry [
	(self valueOf: anEntry) = anEntry value
		ifFalse: [ anEntry putInto: json.
			isChanged := true.
			agentFolder
				forgetSharesOfKey: anEntry keyText
				in: path
				except: anEntry valueDigest ].
	self recordsForWriting
		at: anEntry keyText
		put: (OrderedDictionary new
				at: 'keys' put: anEntry keys;
				at: 'digest' put: anEntry valueDigest;
				yourself)
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> putList: aListEntry restoringRemoved: aBoolean [
	"The entry's missing elements go at the end of the list. An element the folder has already stays the folder's, unless another writer of the folder added it: then it is mine too, and stays while one of us wants it. One the user removed after the workbench added it comes back only when restoring."

	| thePresent theOwned theOthers theAdded |
	thePresent := self digestsOfListAt: aListEntry.
	theOwned := (self ownedDigestsOf: aListEntry) asOrderedCollection.
	theOthers := agentFolder listDigestsOfOthersAt: path key: aListEntry keyText.
	theAdded := OrderedCollection new.
	aListEntry value
		with: aListEntry elementDigests
		do: [ :anElement :aDigest | 
			(thePresent includes: aDigest)
				ifTrue: [ (theOthers includes: aDigest) ifTrue: [ theOwned addIfNotPresent: aDigest ] ]
				ifFalse: [ (aBoolean or: [ (theOwned includes: aDigest) not ])
						ifTrue: [ theAdded add: anElement.
							thePresent := thePresent copyWith: aDigest.
							theOwned addIfNotPresent: aDigest ] ] ].
	theAdded
		ifNotEmpty: [ self
				setList: ((self valueOf: aListEntry) ifNil: [ #() ]) asArray , theAdded asArray
				of: aListEntry ].
	self recordList: aListEntry digests: theOwned
]

{ #category : 'private' }
GtLClaudeSettingsFile >> readJson [
	"An empty file reads as no settings; anything but a JSON object is refused, since the workbench would have to replace it."

	| aFile aJson |
	aFile := self file.
	aFile exists ifFalse: [ ^ OrderedDictionary new ].
	aFile contents trimBoth ifEmpty: [ ^ OrderedDictionary new ].
	aJson := [ GtLCanonicalJson readFile: aFile ]
			on: Error
			do: [ :anError | 
				self
					error: 'the agent folder''s ' , path , ' is not valid JSON: ' , anError messageText ].
	aJson isDictionary
		ifFalse: [ self error: 'the agent folder''s ' , path , ' is not a JSON object' ].
	^ aJson
]

{ #category : 'list ownership' }
GtLClaudeSettingsFile >> recordList: aListEntry digests: theDigests [
	theDigests isEmpty
		ifTrue: [ ^ self listRecords removeKey: aListEntry keyText ifAbsent: [ nil ] ].
	self listRecordsForWriting
		at: aListEntry keyText
		put: (OrderedDictionary new
				at: 'keys' put: aListEntry keys;
				at: 'digests' put: theDigests asArray;
				yourself)
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> recordOf: anEntry [
	^ self records at: anEntry keyText ifAbsent: [ nil ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> records [
	"Key text -> the key path and the digest of the value the workbench wrote, as the folder's manifest keeps them; reading them changes nothing."

	^ agentFolder settingsKeys at: path ifAbsent: [ OrderedDictionary new ]
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> recordsForWriting [
	^ agentFolder settingsKeysForWriting
		at: path
		ifAbsentPut: [ OrderedDictionary new ]
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> removeElementsWithDigests: theDigests of: anEntry [
	| theCurrent theRest |
	theDigests ifEmpty: [ ^ self ].
	theCurrent := self valueOf: anEntry.
	theCurrent isArray ifFalse: [ ^ self ].
	theRest := theCurrent
			reject: [ :each | theDigests includes: (GtLClaudeSettingsEntry digestOf: each) ].
	theRest size = theCurrent size ifTrue: [ ^ self ].
	theRest isEmpty
		ifTrue: [ anEntry removeFrom: json.
			isChanged := true ]
		ifFalse: [ self setList: theRest of: anEntry ]
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> removeOwnedKeysExcept: theKeyTexts [
	"A key the workbench owns that is no longer wanted goes, unless the user changed it (then it is the user's) or a record the writer shares with owns it too."

	(self records keys reject: [ :each | theKeyTexts includes: each ])
		do: [ :aKey | 
			| anEntry |
			anEntry := self entryOfRecord: (self records at: aKey).
			((self ownsUnchanged: anEntry)
				and: [ (agentFolder isSharedKey: aKey in: path) not ])
				ifTrue: [ anEntry removeFrom: json.
					isChanged := true ].
			self records removeKey: aKey ]
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> removeOwnedListElementsExcept: theListEntries [
	"An element the workbench added that no wanted entry has any more goes when it is still there and no other writer of the folder added it too; a list left empty goes."

	self listRecords keys asArray
		do: [ :aKey | 
			| aRecord theWanted theOwned theOthers |
			aRecord := self listRecords at: aKey.
			theWanted := (theListEntries
					detect: [ :each | each keyText = aKey ]
					ifNone: [ nil ])
					ifNil: [ #() ]
					ifNotNil: [ :anEntry | anEntry elementDigests ].
			theOwned := aRecord at: 'digests'.
			theOthers := agentFolder listDigestsOfOthersAt: path key: aKey.
			self
				removeElementsWithDigests: (theOwned
						reject: [ :each | (theWanted includes: each) or: [ theOthers includes: each ] ])
				of: (self listEntryOfRecord: aRecord).
			self
				recordList: (self listEntryOfRecord: aRecord)
				digests: (theOwned select: [ :each | theWanted includes: each ]) ]
]

{ #category : 'writing' }
GtLClaudeSettingsFile >> save [
	"Answers true when the file changed. A file left empty goes only when the workbench created it."

	| aFile |
	self records
		ifEmpty: [ agentFolder settingsKeys removeKey: path ifAbsent: [ nil ] ].
	self listRecords
		ifEmpty: [ agentFolder listElements removeKey: path ifAbsent: [ nil ] ].
	isChanged ifFalse: [ ^ false ].
	aFile := self file.
	(json isEmpty and: [ agentFolder isCreatedSettingsFile: path ])
		ifTrue: [ aFile ensureDelete.
			agentFolder forgetSettingsFile: path ]
		ifFalse: [ aFile exists ifFalse: [ agentFolder noteCreatedSettingsFile: path ].
			GtLCanonicalJson writeInGivenOrder: json toFile: aFile.
			agentFolder ownedFiles at: path put: 'merged' ].
	isChanged := false.
	^ true
]

{ #category : 'initialization' }
GtLClaudeSettingsFile >> setAgentFolder: anAgentFolder path: aRelativePath [
	agentFolder := anAgentFolder.
	path := aRelativePath.
	isChanged := false.
	json := self readJson
]

{ #category : 'private' }
GtLClaudeSettingsFile >> setList: theElements of: anEntry [
	(GtLClaudeSettingsEntry
		inFile: path
		keys: anEntry keys
		value: theElements asArray
		from: anEntry origin) putInto: json.
	isChanged := true
]

{ #category : 'ownership' }
GtLClaudeSettingsFile >> sharingOwnerOf: anEntry [
	"A record the writer shares with that wrote the key as the entry wants it, while the writer does not own it yet: then both own it."

	| aCurrent |
	(anEntry isList or: [ self owns: anEntry ]) ifTrue: [ ^ nil ].
	aCurrent := (self valueOf: anEntry) ifNil: [ ^ nil ].
	(GtLClaudeSettingsEntry digestOf: aCurrent) = anEntry valueDigest
		ifFalse: [ ^ nil ].
	^ agentFolder
		sharingOwnerOfKey: anEntry keyText
		in: path
		digest: anEntry valueDigest
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> stateOfList: aListEntry [
	"How many of the entry's elements are as the workbench added them, were there already, were removed by the user or wait to be written."

	| thePresent theOwned theCounts |
	thePresent := self digestsOfListAt: aListEntry.
	theOwned := self ownedDigestsOf: aListEntry.
	theCounts := OrderedDictionary new.
	aListEntry elementDigests
		do: [ :aDigest | 
			| aState |
			aState := (thePresent includes: aDigest)
					ifTrue: [ (theOwned includes: aDigest)
							ifTrue: [ 'as ' , agentFolder writerName , ' added it' ]
							ifFalse: [ 'in the folder already' ] ]
					ifFalse: [ (theOwned includes: aDigest)
							ifTrue: [ 'removed since ' , agentFolder writerName , ' added it' ]
							ifFalse: [ 'not written yet' ] ].
			theCounts at: aState put: (theCounts at: aState ifAbsent: [ 0 ]) + 1 ].
	^ ', '
		join: (theCounts associations
				collect: [ :each | each value printString , ' ' , each key ])
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> stateOfListRecord: aRecord [
	| thePresent theOwned theThere |
	thePresent := self digestsOfListAt: (self listEntryOfRecord: aRecord).
	theOwned := aRecord at: 'digests'.
	theThere := (theOwned select: [ :each | thePresent includes: each ]) size.
	^ theThere printString , ' of ' , theOwned size printString , ' elements '
		, agentFolder writerName , ' added still there'
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> userValueOf: anEntry [
	"The value the folder gives the key itself: none when the key is absent or still as the workbench wrote it."

	(self ownsUnchanged: anEntry) ifTrue: [ ^ nil ].
	^ self valueOf: anEntry
]

{ #category : 'reading' }
GtLClaudeSettingsFile >> valueOf: anEntry [
	^ anEntry valueIn: json
]
