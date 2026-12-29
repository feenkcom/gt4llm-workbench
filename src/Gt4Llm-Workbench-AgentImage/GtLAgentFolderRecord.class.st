"
I am what one writer owns in an agent folder, so that each writer changes and removes only what it wrote.

I hold the files the writer wrote, each with the digest of what it wrote (or merged, for a settings file it merged keys into), its keys of the Claude settings files with the digest of their value, the elements it added to their lists, and the settings files it created. I am a section of the folder's manifest: its top level for the configuration of the work sessions on the folder ({{gtMethod:GtLAgentFolder>>#configuration}}), `groups.<name>` for the workbench image's other writers ({{gtMethod:GtLAgentFolder>>#groupNamed:}}). Each writer of an agent image has a record of its own, {{gtClass:GtLImageAgentFolderRecord}}.

How a writer uses me:
- {{gtMethod:GtLAgentFolderRecord>>#writeOwnedFile:contents:}} and {{gtMethod:GtLAgentFolderRecord>>#replaceOwnedFiles:}} write whole files: a file that is there and is not mine is never written, and one the user edited since I wrote it is kept ({{gtMethod:GtLAgentFolderRecord>>#isEditedFile:}}).
- {{gtMethod:GtLAgentFolderRecord>>#writeSettingsEntries:}} writes Claude settings keys through {{gtClass:GtLClaudeFolderSettings}}.
- {{gtMethod:GtLAgentFolderRecord>>#removeOwnedFiles}} is for a writer that is done: my keys, list elements and files go, except what the user changed and what a record I share with owns too.

A writer decides with its own record only, with two exceptions: what a record I share with wrote the same is owned by both ({{gtMethod:GtLAgentFolderRecord>>#sharingRecords}}; the workbench image's writers share with none), and a settings file any writer created goes when it ends empty.
"
Class {
	#name : 'GtLAgentFolderRecord',
	#superclass : 'Object',
	#instVars : [
		'folder',
		'name',
		'sectionKeys'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFolderRecord class >> folder: anAgentFolder name: aName sectionKeys: theKeys [
	^ self new
		setFolder: anAgentFolder
		name: aName
		sectionKeys: theKeys
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> changeRows [
	"One row per file I wrote or merged: file, what the workbench did, what it is now."

	^ (self dictionary at: 'files' ifAbsent: [ Dictionary new ]) associations
		collect: [ :each | 
			{each key.
				each value = 'merged'
					ifTrue: [ 'merged its entries' ]
					ifFalse: [ 'wrote it' ].
				self stateOfOwnedFile: each key} ]
]

{ #category : 'settings files' }
GtLAgentFolderRecord >> claudeSettings [
	^ GtLClaudeFolderSettings of: self
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> createdSettingsFiles [
	^ (self dictionary at: 'createdSettingsFiles' ifAbsent: [ #() ]) asArray
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> dictionary [
	"My section of the folder's manifest as the folder holds it now, made when first asked: the folder reads and saves it."

	^ folder manifestSectionAt: sectionKeys
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> directory [
	^ folder directory
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> editedFilesAmong: thePaths [
	^ (thePaths select: [ :each | self isEditedFile: each ]) asArray
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> folder [
	^ folder
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> forgetOwnSettingsFile: aRelativePath [
	(self createdSettingsFiles includes: aRelativePath)
		ifTrue: [ self dictionary
				at: 'createdSettingsFiles'
				put: (self createdSettingsFiles copyWithout: aRelativePath) ].
	(self dictionary at: 'files' ifAbsent: [ Dictionary new ])
		removeKey: aRelativePath
		ifAbsent: [ nil ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> forgetSettingsFile: aRelativePath [
	"The settings file went: no writer of the folder keeps it."

	folder records do: [ :each | each forgetOwnSettingsFile: aRelativePath ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> forgetSharesOfFile: aRelativePath except: aDigest [
	"I wrote the file anew: a record that shared it as it was no longer owns it, and keeps it as written by me."

	self sharingRecords
		do: [ :each | 
			| theFiles |
			theFiles := each dictionary at: 'files' ifAbsent: [ Dictionary new ].
			((theFiles includesKey: aRelativePath)
				and: [ (theFiles at: aRelativePath) ~= aDigest ])
				ifTrue: [ theFiles removeKey: aRelativePath ] ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> forgetSharesOfKey: aKeyText in: aRelativePath except: aDigest [
	"I wrote another value at the key: a record that shared the one before no longer owns it."

	self sharingRecords
		do: [ :each | 
			| theKeys |
			theKeys := each settingsKeys at: aRelativePath ifAbsent: [ Dictionary new ].
			((each keyDigestAt: aKeyText in: aRelativePath) ifNil: [ aDigest ]) = aDigest
				ifFalse: [ theKeys removeKey: aKeyText.
					theKeys ifEmpty: [ each settingsKeys removeKey: aRelativePath ] ] ]
]

{ #category : 'views' }
GtLAgentFolderRecord >> gtOwnedFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Owned';
		priority: 5;
		question: 'Which files and Claude settings keys does this writer own in the agent folder, and what is each now?';
		items: [ (self changeRows
				collect: [ :each | each first -> (each second , ', ' , (GtLViewText of: each third)) ])
				, (self settingsKeys associations
						collect: [ :each | 
							each key
								-> ('keys ' , (', ' join: (each value keys collect: [ :aKey | aKey asString ]))) ]) ];
		column: 'File'
			text: [ :each | each key ]
			width: 240;
		column: 'Owned' text: [ :each | each value ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> handOverCreatedSettingsFiles [
	"I am done while records I share with stay: a settings file I created that is still there becomes created by one of them, so that it still goes when it ends empty."

	| anHeir |
	anHeir := self sharingRecords
			detect: [ :each | each isEmpty not ]
			ifNone: [ ^ self ].
	(self createdSettingsFiles
		select: [ :each | 
			(self directory resolveString: each) exists
				and: [ (anHeir createdSettingsFiles includes: each) not ] ])
		do: [ :each | anHeir noteCreatedSettingsFile: each ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> isCreatedSettingsFile: aRelativePath [
	"Whether a writer of the folder created the settings file, me or another: it goes when it ends empty, whoever empties it."

	^ folder records
		anySatisfy: [ :each | each createdSettingsFiles includes: aRelativePath ]
]

{ #category : 'testing' }
GtLAgentFolderRecord >> isEditedFile: aRelativePath [
	"I wrote the file and it is no longer as I wrote it; a file I merged into, or one that is gone, is not edited."

	| aFile aDigest |
	aDigest := self ownedFiles at: aRelativePath ifAbsent: [ ^ false ].
	aDigest = 'merged' ifTrue: [ ^ false ].
	aFile := self directory resolveString: aRelativePath.
	^ aFile exists
		and: [ (GtLCanonicalJson digestOfText: aFile contents) ~= aDigest ]
]

{ #category : 'testing' }
GtLAgentFolderRecord >> isEmpty [
	^ (self dictionary at: 'files' ifAbsent: [ #() ]) isEmpty
		and: [ self settingsKeys isEmpty
				and: [ self listElements isEmpty and: [ self createdSettingsFiles isEmpty ] ] ]
]

{ #category : 'testing' }
GtLAgentFolderRecord >> isSameRecordAs: aRecord [
	^ aRecord class = self class and: [ aRecord sectionKeys = sectionKeys ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> isSharedFile: aRelativePath [
	^ self sharingRecords anySatisfy: [ :each | each ownsFile: aRelativePath ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> isSharedKey: aKeyText in: aRelativePath [
	^ self sharingRecords
		anySatisfy: [ :each | (each keyDigestAt: aKeyText in: aRelativePath) notNil ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> keyDigestAt: aKeyText in: aRelativePath [
	^ ((self settingsKeys at: aRelativePath ifAbsent: [ Dictionary new ])
		at: aKeyText
		ifAbsent: [ nil ])
		ifNotNil: [ :aRecord | aRecord at: 'digest' ifAbsent: [ nil ] ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> listDigestsOfOthersAt: aRelativePath key: aKeyText [
	"The digests of the elements other writers of the folder added to the list at aKeyText of a settings file."

	^ self otherRecords
		flatCollect: [ :aRecord | 
			((aRecord listElements at: aRelativePath ifAbsent: [ Dictionary new ])
				at: aKeyText
				ifAbsent: [ nil ])
				ifNil: [ #() ]
				ifNotNil: [ :aListRecord | aListRecord at: 'digests' ifAbsent: [ #() ] ] ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> listElements [
	"Per Claude settings file, the lists I added elements to: each key path with the digests of the elements I added. Reading them changes nothing."

	^ self dictionary at: 'listElements' ifAbsent: [ OrderedDictionary new ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> listElementsForWriting [
	^ self dictionary at: 'listElements' ifAbsentPut: [ OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> name [
	^ name
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> noteCreatedSettingsFile: aRelativePath [
	self dictionary
		at: 'createdSettingsFiles'
		put: (self createdSettingsFiles copyWith: aRelativePath)
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> noteWrittenBy: aWriterLabel vmSession: anId at: aDateAndTime [
	"The workbench's manifest says who configured the folder (configurationOwner): its records note nothing."

	
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> otherRecords [
	^ folder records reject: [ :each | each isSameRecordAs: self ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> ownedFiles [
	^ self dictionary at: 'files' ifAbsentPut: [ OrderedDictionary new ]
]

{ #category : 'testing' }
GtLAgentFolderRecord >> ownsFile: aRelativePath [
	^ (self dictionary at: 'files' ifAbsent: [ Dictionary new ])
		includesKey: aRelativePath
]

{ #category : 'testing' }
GtLAgentFolderRecord >> ownsKey: aKeyText in: aRelativePath [
	"Whether I own the key, or added elements to the list at it, in the settings file."

	^ ((self settingsKeys at: aRelativePath ifAbsent: [ Dictionary new ])
		includesKey: aKeyText)
		or: [ (self listElements at: aRelativePath ifAbsent: [ Dictionary new ])
				includesKey: aKeyText ]
]

{ #category : 'printing' }
GtLAgentFolderRecord >> printOn: aStream [
	aStream
		nextPutAll: 'Record ';
		nextPutAll: name;
		nextPutAll: ' of ';
		print: folder
]

{ #category : 'removing' }
GtLAgentFolderRecord >> releaseOwnedFile: aRelativePath [
	"Deleted when it is as I wrote it and no record I share with owns it; I forget it either way. Answers whether it was deleted."

	| aFile isDeleted |
	aFile := self directory resolveString: aRelativePath.
	isDeleted := (aFile exists
			and: [ (GtLCanonicalJson digestOfText: aFile contents)
					= (self ownedFiles at: aRelativePath) ])
			and: [ (self isSharedFile: aRelativePath) not ].
	isDeleted ifTrue: [ aFile delete ].
	self ownedFiles removeKey: aRelativePath.
	^ isDeleted
]

{ #category : 'removing' }
GtLAgentFolderRecord >> removeOwnedFiles [
	"For a writer that is done (the last Delete of a user's own folder, or a work session leaving a shared one): my keys and list elements go unless the user changed them or a record I share with owns them too, my files go when they are as I wrote them and no record I share with owns them. Answers the relative paths changed or deleted."

	| theTouched |
	theTouched := ((self claudeSettings apply: #() restoringRemoved: false)
			collect: [ :each | each path ]) asOrderedCollection.
	(self ownedFiles associations reject: [ :each | each value = 'merged' ])
		do: [ :each | (self releaseOwnedFile: each key) ifTrue: [ theTouched add: each key ] ].
	^ theTouched asArray
]

{ #category : 'writing' }
GtLAgentFolderRecord >> replaceJsonAt: theKeys in: aRelativePath with: aValue [
	"I own the value at these keys and rewrite it; every other key of the file is the user's and stays."

	| aFile aJson |
	aFile := self directory resolveString: aRelativePath.
	aJson := aFile exists
			ifTrue: [ GtLCanonicalJson readFile: aFile ]
			ifFalse: [ OrderedDictionary new ].
	(GtLClaudeSettingsEntry
		inFile: aRelativePath
		keys: theKeys
		value: aValue
		from: 'the workbench') putInto: aJson.
	GtLCanonicalJson writeInGivenOrder: aJson toFile: aFile.
	self ownedFiles at: aRelativePath put: 'merged'.
	^ aFile
]

{ #category : 'writing' }
GtLAgentFolderRecord >> replaceOwnedFiles: aDictionary [
	"aDictionary maps relative paths to contents: they become my files. A file I wrote that is not among them goes when it is as I wrote it, and is the user's otherwise; one the user changed since I wrote it is kept as it is (editedFilesAmong: says which); the settings files I merged keys into are not files of this kind. Answers the files written; an existing file I do not own is kept."

	| theWritten |
	(self ownedFiles associations
		reject: [ :each | each value = 'merged' or: [ aDictionary includesKey: each key ] ])
		do: [ :each | self releaseOwnedFile: each key ].
	theWritten := OrderedCollection new.
	aDictionary
		keysAndValuesDo: [ :aPath :aContents | 
			(self isEditedFile: aPath)
				ifFalse: [ (self writeOwnedFile: aPath contents: aContents)
						ifNotNil: [ :aFile | theWritten add: aFile ] ] ].
	^ theWritten asArray
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> saveManifest [
	folder saveManifest
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> sectionKeys [
	^ sectionKeys
]

{ #category : 'initialization' }
GtLAgentFolderRecord >> setFolder: anAgentFolder name: aName sectionKeys: theKeys [
	folder := anAgentFolder.
	name := aName.
	sectionKeys := theKeys asArray
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> settingsKeys [
	"Per Claude settings file, the keys I own: each key path with the digest of the value I wrote. Reading them changes nothing."

	^ self dictionary at: 'settingsKeys' ifAbsent: [ OrderedDictionary new ]
]

{ #category : 'manifest' }
GtLAgentFolderRecord >> settingsKeysForWriting [
	^ self dictionary at: 'settingsKeys' ifAbsentPut: [ OrderedDictionary new ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> shareFile: aRelativePath digest: aDigest [
	self ownedFiles at: aRelativePath put: aDigest
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> sharingOwnerOfFile: aRelativePath digest: aDigest [
	"A record I share with that wrote the file with this digest, as the folder holds it now; nil when there is none."

	| aFile |
	aFile := self directory resolveString: aRelativePath.
	(aFile exists
		and: [ (GtLCanonicalJson digestOfText: aFile contents) = aDigest ])
		ifFalse: [ ^ nil ].
	^ self sharingRecords
		detect: [ :each | 
			((each dictionary at: 'files' ifAbsent: [ Dictionary new ])
				at: aRelativePath
				ifAbsent: [ nil ]) = aDigest ]
		ifNone: [ nil ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> sharingOwnerOfKey: aKeyText in: aRelativePath digest: aDigest [
	^ self sharingRecords
		detect: [ :each | (each keyDigestAt: aKeyText in: aRelativePath) = aDigest ]
		ifNone: [ nil ]
]

{ #category : 'sharing' }
GtLAgentFolderRecord >> sharingRecords [
	"The records that own a file or key with me when we write the same: none for the workbench image's writers."

	^ #()
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> stateOfOwnedFile: aRelativePath [
	"A merged file is the user's own, with my entries in it: only its presence is checked."

	| aFile aDigest |
	aFile := self directory resolveString: aRelativePath.
	aFile exists ifFalse: [ ^ 'missing' ].
	aDigest := self ownedFiles at: aRelativePath.
	aDigest = 'merged' ifTrue: [ ^ 'present' ].
	^ (GtLCanonicalJson digestOfText: aFile contents) = aDigest
		ifTrue: [ 'as ' , self writerName , ' wrote it' ]
		ifFalse: [ 'changed since ' , self writerName , ' wrote it' ]
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> stateOfSettingsEntry: anEntry [
	^ [ self claudeSettings stateOf: anEntry ]
		on: Error
		do: [ :anError | anError messageText ]
]

{ #category : 'writing' }
GtLAgentFolderRecord >> writeOwnedFile: aRelativePath contents: aString [
	| aFile aDigest |
	aFile := self directory resolveString: aRelativePath.
	(aFile exists and: [ (self ownedFiles includesKey: aRelativePath) not ])
		ifTrue: [ ^ nil ].
	aDigest := GtLCanonicalJson digestOfText: aString withUnixLineEndings.
	(GtLAtomicFile on: aFile) write: aString withUnixLineEndings.
	self ownedFiles at: aRelativePath put: aDigest.
	self forgetSharesOfFile: aRelativePath except: aDigest.
	^ aFile
]

{ #category : 'writing' }
GtLAgentFolderRecord >> writeSettingsEntries: theEntries [
	"The folder's Claude settings get what theEntries decide (GtLClaudeFolderSettings). Answers the files written."

	^ (self claudeSettings apply: theEntries restoringRemoved: false)
		collect: [ :each | each file ]
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> writerName [
	"Who wrote what I own, in the states the views and plans say."

	^ 'the workbench'
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> writtenByText [
	"Who wrote what I own, as the views of the agent folder say it."

	^ sectionKeys isEmpty
		ifTrue: [ 'the workbench image' ]
		ifFalse: [ 'the workbench image (' , name , ')' ]
]

{ #category : 'accessing' }
GtLAgentFolderRecord >> writtenRows [
	"When and by what I was written, for the folder's Manifest view: the workbench's manifest says it at the top (configurationOwner)."

	^ #()
]
