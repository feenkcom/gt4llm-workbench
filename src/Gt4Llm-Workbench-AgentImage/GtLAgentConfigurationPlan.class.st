"
I am what one writer will do in an agent folder, decided before anything is written.

For each contribution of the writer (a whole file, {{gtClass:GtLAgentFileContribution}}, or a settings key, {{gtClass:GtLClaudeSettingsEntry}}), and for each file and key its record owns that it does not contribute any more, a row ({{gtClass:GtLAgentConfigurationRow}}) says whether it is written, unchanged, shared, kept, replaced with a backup or removed, and why ({{gtMethod:GtLAgentConfigurationPlan>>#rows}}). I decide with the writer's own record ({{gtMethod:GtLAgentConfigurationPlan>>#record}}) and the folder's Claude settings ({{gtClass:GtLClaudeFolderSettings}}), so that what another writer or the user owns stays. The rows are decided once, from the folder as it is before I write, so they are what applying does.

- A file the user edited since the writer wrote it is kept, or, with editedFiles #replace, backed up and written again.
- A file or key that another agent image record wrote the same is shared: both own it.
- {{gtMethod:GtLAgentConfigurationPlan>>#beRestoringRemoved}} writes again the keys and list elements the user removed, as Refresh configuration does; a start does not.

{{gtMethod:GtLAgentConfigurationPlan>>#applyAs:vmSession:}} does what my rows say and saves the record with who wrote it; when a write fails halfway the record is saved first, so it says what was written. {{gtClass:GtLWriteAgentConfigurationAction}} makes and applies me at every start.
"
Class {
	#name : 'GtLAgentConfigurationPlan',
	#superclass : 'Object',
	#instVars : [
		'contributions',
		'agentFolder',
		'editedFiles',
		'rows',
		'backupDirectory',
		'record',
		'restoringRemoved',
		'keyEntries'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentConfigurationPlan class >> of: theContributions for: aRecord editedFiles: aSymbol [
	^ self new
		setContributions: theContributions asArray
		record: aRecord
		editedFiles: aSymbol
]

{ #category : 'applying' }
GtLAgentConfigurationPlan >> apply [
	"Does what my rows say, from the folder as it was when they were decided, and answers them; the record's manifest is not saved (applyAs:vmSession:)."

	| theRows |
	theRows := self rows.
	theRows do: [ :aRow | aRow isFileRow ifTrue: [ self applyFileRow: aRow ] ].
	self applyKeys.
	^ theRows
]

{ #category : 'applying' }
GtLAgentConfigurationPlan >> applyAs: aWriterLabel vmSession: anId [
	"Applies me and saves the record's manifest with who wrote it; when a write fails halfway, the manifest is saved first, so that it records what was written, and the error of the write is the one raised, saying so when that save failed too."

	| theRows |
	theRows := [ self apply ]
			on: Error
			do: [ :anError | 
				[ self saveRecordWrittenBy: aWriterLabel vmSession: anId ]
					on: Error
					do: [ :aSaveError | 
						anError
							messageText: anError messageText , ' (the record of what was written was not saved: '
									, aSaveError messageText , ')' ].
				anError pass ].
	self saveRecordWrittenBy: aWriterLabel vmSession: anId.
	^ theRows
]

{ #category : 'applying' }
GtLAgentConfigurationPlan >> applyFileRow: aRow [
	"A file no longer contributed goes when it is as the record's writer wrote it and no record it shares with owns it, and the record forgets it either way; a shared file becomes the record's too."

	aRow contribution ifNil: [ ^ record releaseOwnedFile: aRow path ].
	aRow decision = #share
		ifTrue: [ ^ record
				shareFile: aRow path
				digest: (GtLCanonicalJson digestOfText: aRow contribution contents withUnixLineEndings) ].
	aRow decision = #replace ifTrue: [ self backUp: aRow path ].
	(#(#write #replace) includes: aRow decision)
		ifTrue: [ record writeOwnedFile: aRow path contents: aRow contribution contents ]
]

{ #category : 'applying' }
GtLAgentConfigurationPlan >> applyKeys [
	record claudeSettings
		apply: keyEntries
		restoringRemoved: self isRestoringRemoved
]

{ #category : 'applying' }
GtLAgentConfigurationPlan >> backUp: aRelativePath [
	| aFile |
	aFile := agentFolder directory resolveString: aRelativePath.
	(GtLAtomicFile on: (self backupDirectory resolveString: aRelativePath))
		write: aFile contents
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> backupDirectory [
	^ backupDirectory
		ifNil: [ backupDirectory := agentFolder backupsDirectory
					/ ('agent-image-' , DateAndTime now asUnixTime printString) ]
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> beRestoringRemoved [
	"Refresh configuration, of the workbench image and through the control channel: keys and list elements the user removed since the record's writer wrote them are written again; a start does not."

	restoringRemoved := true
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> changedRows [
	^ self rows select: [ :each | each changesTheFolder ]
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> contributions [
	^ contributions
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> droppedFileRows [
	"A file the record wrote that no contribution names any more goes when it is as its writer wrote it; edited, it is the user's; owned by a record it shares with too, it stays theirs."

	| thePaths |
	thePaths := self fileContributions collect: [ :each | each path ].
	^ ((record ownedFiles associations
		reject: [ :each | each value = 'merged' or: [ thePaths includes: each key ] ])
		collect: [ :each | 
			(record isEditedFile: each key)
				ifTrue: [ self
						row: each key
						key: nil
						decision: #keep
						reason: 'no longer contributed, edited since ' , record writerName
								, ' wrote it: the user''s now'
						for: nil ]
				ifFalse: [ (record isSharedFile: each key)
						ifTrue: [ self
								row: each key
								key: nil
								decision: #keep
								reason: 'no longer contributed, written by another agent image record too: it keeps it'
								for: nil ]
						ifFalse: [ self
								row: each key
								key: nil
								decision: #remove
								reason: 'no longer contributed'
								for: nil ] ] ]) asArray
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> droppedKeyRowsIn: aSettings [
	"A key or list the record owns that no contribution names any more: it goes unless the user changed it or a record it shares with owns it too; the elements of a list it added go."

	| theWanted theRows |
	theWanted := (keyEntries collect: [ :each | each file -> each keyText ]) asSet.
	theRows := OrderedCollection new.
	record settingsKeys
		keysAndValuesDo: [ :aPath :theRecords | 
			theRecords
				keysAndValuesDo: [ :aKey :aRecord | 
					(theWanted includes: aPath -> aKey)
						ifFalse: [ theRows
								add: (self
										droppedRowOfKey: aKey
										record: aRecord
										in: (aSettings fileAt: aPath)) ] ] ].
	record listElements
		keysAndValuesDo: [ :aPath :theRecords | 
			theRecords keys
				do: [ :aKey | 
					(theWanted includes: aPath -> aKey)
						ifFalse: [ theRows
								add: (self
										row: aPath
										key: aKey
										decision: #remove
										reason: 'no longer contributed: the elements ' , record writerName
												, ' added go'
										for: nil) ] ] ].
	^ theRows asArray
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> droppedRowOfKey: aKey record: aKeyRecord in: aSettingsFile [
	(aSettingsFile ownsUnchanged: (aSettingsFile entryOfRecord: aKeyRecord))
		ifFalse: [ ^ self
				row: aSettingsFile path
				key: aKey
				decision: #keep
				reason: 'no longer contributed, changed by the user: the user''s now'
				for: nil ].
	^ (record isSharedKey: aKey in: aSettingsFile path)
		ifTrue: [ self
				row: aSettingsFile path
				key: aKey
				decision: #keep
				reason: 'no longer contributed, written by another agent image record too: it keeps it'
				for: nil ]
		ifFalse: [ self
				row: aSettingsFile path
				key: aKey
				decision: #remove
				reason: 'no longer contributed'
				for: nil ]
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> fileContributions [
	^ contributions select: [ :each | each isFileContribution ]
]

{ #category : 'views' }
GtLAgentConfigurationPlan >> gtFilesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Files';
		priority: 20;
		question: 'Which whole files does the writer contribute, from where, and how big are they?';
		items: [ self fileContributions ];
		column: 'File' text: [ :each | each path ];
		column: 'From'
			text: [ :each | each origin ]
			width: 200;
		column: 'Size'
			text: [ :each | each contents size printString ]
			width: 70
]

{ #category : 'views' }
GtLAgentConfigurationPlan >> gtPlanFor: aView [
	<gtView>
	^ GtLAgentConfigurationRow
		listIn: aView
		title: 'Plan'
		question: 'What does the writer do with each file and settings key it contributes, and with those its record holds and it no longer gets, and why?'
		rows: [ self rows ]
]

{ #category : 'testing' }
GtLAgentConfigurationPlan >> isRestoringRemoved [
	^ restoringRemoved = true
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> isUnchanged: anEntry in: aSettings [
	"A list is unchanged when the file holds its elements; without restoring, an element the user removed after the record's writer added it counts as there."

	| aFile |
	aFile := aSettings fileOf: anEntry.
	anEntry isList
		ifTrue: [ | theCounted |
			theCounted := (aFile digestsOfListAt: anEntry) asOrderedCollection.
			self isRestoringRemoved
				ifFalse: [ theCounted addAll: (aFile ownedDigestsOf: anEntry) ].
			^ theCounted includesAll: anEntry elementDigests ].
	^ (aFile ownsUnchanged: anEntry)
		and: [ (aFile valueOf: anEntry) = anEntry value ]
]

{ #category : 'private' }
GtLAgentConfigurationPlan >> joinedListsOf: theEntries [
	"List entries of one key of one file become one: a record owns the elements of a list key once, whichever contribution gave them."

	| theJoined |
	theJoined := OrderedCollection new.
	theEntries
		do: [ :anEntry | 
			(anEntry isList
				and: [ theJoined anySatisfy: [ :each | each isList and: [ each isAtKeyOf: anEntry ] ] ])
				ifTrue: [ | aFirst |
					aFirst := theJoined
							detect: [ :each | each isList and: [ each isAtKeyOf: anEntry ] ].
					theJoined
						at: (theJoined indexOf: aFirst)
						put: (aFirst withElementsOf: anEntry) ]
				ifFalse: [ theJoined add: anEntry ] ].
	^ theJoined asArray
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> keptReasonOfFile: aRelativePath [
	"A file the record does not own: another writer's, or the folder's own."

	^ (record otherRecords
		detect: [ :each | each ownsFile: aRelativePath ]
		ifNone: [ nil ])
		ifNil: [ 'kept: the folder''s own' ]
		ifNotNil: [ :anOther | 'kept: written by ' , anOther writtenByText ]
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> keyEntries [
	^ keyEntries
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> keyRows [
	^ self rows reject: [ :each | each isFileRow ]
]

{ #category : 'printing' }
GtLAgentConfigurationPlan >> printOn: aStream [
	aStream
		nextPutAll: 'Agent configuration plan: ';
		print: self changedRows size;
		nextPutAll: ' changes'
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> record [
	"The writer's record of the agent folder I decide with: what the other records own is not mine."

	^ record
]

{ #category : 'private' }
GtLAgentConfigurationPlan >> row: aPath key: aKeyTextOrNil decision: aSymbol reason: aString for: aContribution [
	^ (GtLAgentConfigurationRow
		path: aPath
		key: aKeyTextOrNil
		decision: aSymbol
		reason: aString)
		contribution: aContribution;
		yourself
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> rowOfEntry: anEntry in: aSettings [
	| aDecision |
	(aSettings yields: anEntry)
		ifTrue: [ ^ self
				row: anEntry file
				key: anEntry keyText
				decision: #remove
				reason: 'the folder sets it itself now'
				for: anEntry ].
	((aSettings fileOf: anEntry) sharingOwnerOf: anEntry)
		ifNotNil: [ :anOwner | 
			^ self
				row: anEntry file
				key: anEntry keyText
				decision: #share
				reason: 'the same as written by ' , anOwner writtenByText , ': both own it'
				for: anEntry ].
	aDecision := aSettings decisionFor: anEntry.
	aDecision = #write
		ifFalse: [ ^ (self isRestoringRemoved and: [ aSettings isToRestore: anEntry ])
				ifTrue: [ self
						row: anEntry file
						key: anEntry keyText
						decision: #write
						reason: 'removed since ' , record writerName , ' wrote it: written again'
						for: anEntry ]
				ifFalse: [ self
						row: anEntry file
						key: anEntry keyText
						decision: #keep
						reason: (aSettings stateOf: anEntry)
						for: anEntry ] ].
	^ (self isUnchanged: anEntry in: aSettings)
		ifTrue: [ self
				row: anEntry file
				key: anEntry keyText
				decision: #unchanged
				reason: ''
				for: anEntry ]
		ifFalse: [ self
				row: anEntry file
				key: anEntry keyText
				decision: #write
				reason: (aSettings stateOf: anEntry)
				for: anEntry ]
]

{ #category : 'deciding' }
GtLAgentConfigurationPlan >> rowOfFile: aContribution [
	"The record's and as its writer wrote it: written when it changed; edited by the user: kept, or replaced with a backup; not the record's: shared when a record it shares with wrote it the same, kept otherwise."

	| aPath aFile aWriter aDigest |
	aPath := aContribution path.
	aFile := agentFolder directory resolveString: aPath.
	aWriter := record writerName.
	aDigest := GtLCanonicalJson
			digestOfText: aContribution contents withUnixLineEndings.
	(record ownedFiles includesKey: aPath)
		ifFalse: [ aFile exists
				ifFalse: [ ^ self
						row: aPath
						key: nil
						decision: #write
						reason: 'new'
						for: aContribution ].
			^ (record sharingOwnerOfFile: aPath digest: aDigest)
				ifNil: [ self
						row: aPath
						key: nil
						decision: #keep
						reason: (self keptReasonOfFile: aPath)
						for: aContribution ]
				ifNotNil: [ :anOwner | 
					self
						row: aPath
						key: nil
						decision: #share
						reason: 'the same as written by ' , anOwner writtenByText
								, ': both own it'
						for: aContribution ] ].
	aFile exists
		ifFalse: [ ^ self
				row: aPath
				key: nil
				decision: #write
				reason: 'removed since ' , aWriter , ' wrote it'
				for: aContribution ].
	(record isEditedFile: aPath)
		ifTrue: [ ^ editedFiles = #replace
				ifTrue: [ self
						row: aPath
						key: nil
						decision: #replace
						reason: 'edited since ' , aWriter , ' wrote it: backed up into '
								, agentFolder backupsDirectory fullName
						for: aContribution ]
				ifFalse: [ self
						row: aPath
						key: nil
						decision: #keep
						reason: 'edited since ' , aWriter , ' wrote it'
						for: aContribution ] ].
	^ aDigest = (record ownedFiles at: aPath)
		ifTrue: [ self
				row: aPath
				key: nil
				decision: #unchanged
				reason: ''
				for: aContribution ]
		ifFalse: [ self
				row: aPath
				key: nil
				decision: #write
				reason: 'the writer changed it'
				for: aContribution ]
]

{ #category : 'accessing' }
GtLAgentConfigurationPlan >> rows [
	"What I do, decided from the folder as it is before I write: the contributed files, the files the record wrote and no longer gets, the contributed keys, the keys the record owns and no longer gets."

	^ rows
		ifNil: [ | aSettings |
			aSettings := record claudeSettings.
			rows := (self fileContributions collect: [ :each | self rowOfFile: each ])
					, self droppedFileRows
					, (keyEntries collect: [ :each | self rowOfEntry: each in: aSettings ])
					, (self droppedKeyRowsIn: aSettings) ]
]

{ #category : 'private' }
GtLAgentConfigurationPlan >> saveRecordWrittenBy: aWriterLabel vmSession: anId [
	record
		noteWrittenBy: aWriterLabel
		vmSession: anId
		at: DateAndTime now.
	record saveManifest
]

{ #category : 'initialization' }
GtLAgentConfigurationPlan >> setContributions: theContributions record: aRecord editedFiles: aSymbol [
	contributions := theContributions.
	record := aRecord.
	agentFolder := aRecord folder.
	editedFiles := aSymbol.
	keyEntries := self
			joinedListsOf: (theContributions reject: [ :each | each isFileContribution ])
]
