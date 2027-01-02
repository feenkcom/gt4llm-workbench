"
I am the Claude Code settings files of one agent folder (.claude/settings.local.json and .claude/settings.json) as one writer sees them: for each key the writer wants ({{gtClass:GtLClaudeSettingsEntry}}) I decide whether it is written.

Claude Code reads .claude/settings.local.json before .claude/settings.json, so a value in either can win over what a writer puts. For each entry ({{gtClass:GtLClaudeSettingsEntry}}) {{gtMethod:GtLClaudeFolderSettings>>#decisionFor:}} answers, with the writer's record:
- #write when nothing in the folder decides otherwise;
- #keep for a key the folder sets itself, or one the user changed or removed after the writer wrote it, unless the entry is rewritten at every run;
- #conflict for a required key the folder sets otherwise where it wins: {{gtMethod:GtLClaudeFolderSettings>>#conflictsWith:}} says why, and the request is refused;
- #blocked when a parent key holds another kind of value.

A list entry ({{gtClass:GtLClaudeSettingsListEntry}}) is written unless it is blocked: its elements join the folder's. {{gtMethod:GtLClaudeFolderSettings>>#apply:restoringRemoved:}} writes what the entries decide into my files ({{gtClass:GtLClaudeSettingsFile}}) and removes the keys and elements the writer owns that no entry wants any more, or that the folder has set itself since; restoring writes again what the user removed, as Refresh configuration does. {{gtMethod:GtLClaudeFolderSettings>>#stateOf:}} says in words what the folder holds at a key, for the views and the plans.
"
Class {
	#name : 'GtLClaudeFolderSettings',
	#superclass : 'Object',
	#instVars : [
		'agentFolder',
		'files'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLClaudeFolderSettings class >> of: anAgentFolder [
	^ self new setAgentFolder: anAgentFolder
]

{ #category : 'writing' }
GtLClaudeFolderSettings >> apply: theEntries restoringRemoved: aBoolean [
	"Writes what theEntries decide, and removes the keys and list elements the workbench owns that none of them wants or that the folder now sets itself. Restoring writes again the keys and elements the user removed, as Refresh configuration does. Answers the files that changed."

	| theWanted thePaths |
	theWanted := theEntries reject: [ :each | self yields: each ].
	theWanted do: [ :anEntry | anEntry applyIn: self restoringRemoved: aBoolean ].
	thePaths := ((theEntries collect: [ :each | each file ]) asArray
			, agentFolder settingsKeys keys asArray
			, agentFolder listElements keys asArray) asSet.
	thePaths
		do: [ :aPath | 
			| theInFile |
			theInFile := theWanted select: [ :each | each file = aPath ].
			(self fileAt: aPath)
				removeOwnedKeysExcept: ((theInFile reject: [ :each | each isList ]) collect: [ :each | each keyText ]);
				removeOwnedListElementsExcept: (theInFile select: [ :each | each isList ]) ].
	^ (files values select: [ :each | each save ]) asArray
]

{ #category : 'validating' }
GtLClaudeFolderSettings >> conflictsWith: theEntries [
	"Why the folder cannot take theEntries: a required key it sets otherwise, or one it has no place for."

	^ (theEntries select: [ :each | each isRequired ])
		inject: OrderedCollection new
		into: [ :theTexts :anEntry | 
			| aDecision |
			aDecision := self decisionFor: anEntry.
			aDecision = #conflict
				ifTrue: [ theTexts
						add: 'the agent folder sets ' , anEntry keyText , ' to '
								, (self describe: (self overridingValueOf: anEntry))
								, ', but the Claude settings type needs ' , anEntry valueText
								, ': remove it from the folder, or choose another Claude settings type or folder' ].
			aDecision = #blocked
				ifTrue: [ theTexts
						add: 'the agent folder''s ' , (self fileOf: anEntry) fileName
								, ' gives a parent key of ' , anEntry keyText
								, ' another kind of value, so the Claude settings type cannot set it' ].
			theTexts ]
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> decisionFor: anEntry [
	"#write, #keep (the folder's own value, or a key the user removed), #conflict (a required key the folder sets otherwise where it wins) or #blocked (a parent key holds something else). A list entry is written unless blocked: its elements join the folder's."

	^ anEntry decisionIn: self
]

{ #category : 'private' }
GtLClaudeFolderSettings >> describe: aFileValue [
	"aFileValue is a file path -> a value, as folderValueOf: answers it."

	^ (GtLClaudeSettingsEntry textOf: aFileValue value) , ' in '
		, (self fileAt: aFileValue key) fileName
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> effectiveValueOf: anEntry [
	"The file and the value Claude Code reads for the entry's key, whoever wrote it; nil when no file gives one."

	anEntry readOrder
		do: [ :aPath | 
			((self fileAt: aPath) valueOf: (anEntry inFile: aPath))
				ifNotNil: [ :aValue | ^ aPath -> aValue ] ].
	^ nil
]

{ #category : 'accessing' }
GtLClaudeFolderSettings >> fileAt: aRelativePath [
	^ files
		at: aRelativePath
		ifAbsentPut: [ GtLClaudeSettingsFile on: agentFolder path: aRelativePath ]
]

{ #category : 'accessing' }
GtLClaudeFolderSettings >> fileOf: anEntry [
	^ self fileAt: anEntry file
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> folderValueOf: anEntry [
	"The file and the value the folder itself gives the entry's key, the winning file first as Claude Code reads it; nil when it gives none."

	anEntry readOrder
		do: [ :aPath | 
			((self fileAt: aPath) userValueOf: (anEntry inFile: aPath))
				ifNotNil: [ :aValue | ^ aPath -> aValue ] ].
	^ nil
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> isKeyToRestore: anEntry [
	| aFile |
	aFile := self fileOf: anEntry.
	^ (aFile isRemovedByTheUser: anEntry)
		and: [ (self folderValueOf: anEntry) isNil and: [ aFile canHold: anEntry ] ]
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> isListToRestore: aListEntry [
	^ (self listDecisionFor: aListEntry) = #write
		and: [ (self fileOf: aListEntry) hasRemovedElementsOf: aListEntry ]
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> isToRestore: anEntry [
	"A key the user removed after the workbench wrote it, that the folder does not set elsewhere and still has a place for; for a list, an element the user removed after the workbench added it."

	^ anEntry isToRestoreIn: self
]

{ #category : 'validating' }
GtLClaudeFolderSettings >> keptValueNotesFor: theEntries [
	"What a user's own folder keeps of another value than the workbench's (a value equal to it, such as the one another work session on the folder wrote, is no note), and where the workbench's value wins over another value of the folder, as a person reads it before Create. The elements of a list join the folder's: nothing is kept instead of them."

	^ ((theEntries reject: [ :each | each isList ])
		inject: OrderedCollection new
		into: [ :theNotes :anEntry | 
			| aFound |
			aFound := self folderValueOf: anEntry.
			(aFound notNil
				and: [ anEntry isRequired not and: [ (anEntry agreesWith: aFound value) not ] ])
				ifTrue: [ theNotes
						add: 'the agent folder keeps its own ' , anEntry keyText , ' ('
								, (self describe: aFound) , ')' ].
			(aFound notNil
				and: [ anEntry isRequired
						and: [ (anEntry agreesWith: aFound value) not
								and: [ (self decisionFor: anEntry) = #write ] ] ])
				ifTrue: [ theNotes
						add: 'the workbench sets ' , anEntry keyText , ' to ' , anEntry valueText , ' in '
								, (self fileOf: anEntry) fileName , ', over ' , (self describe: aFound)
								, ': Claude Code started in this folder by hand gets it too, until the last work session on it is deleted' ].
			theNotes ]) asArray
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> keyDecisionFor: anEntry [
	| aFile |
	aFile := self fileOf: anEntry.
	(aFile canHold: anEntry) ifFalse: [ ^ #blocked ].
	(aFile sharingOwnerOf: anEntry) ifNotNil: [ ^ #write ].
	anEntry isRequired
		ifTrue: [ ^ (self overridingValueOf: anEntry)
				ifNil: [ #write ]
				ifNotNil: [ :aFound | (anEntry agreesWith: aFound value) ifTrue: [ #keep ] ifFalse: [ #conflict ] ] ].
	(anEntry isRewrittenEachRun and: [ aFile owns: anEntry ]) ifTrue: [ ^ #write ].
	(self folderValueOf: anEntry) ifNotNil: [ ^ #keep ].
	(aFile isRemovedByTheUser: anEntry) ifTrue: [ ^ #keep ].
	^ #write
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> keyStateOf: anEntry [
	| aFile aDecision |
	aFile := self fileOf: anEntry.
	(self yields: anEntry)
		ifTrue: [ ^ self writerName , '''s value still wins over '
				, (self describe: (self folderValueOf: anEntry))
				, ': Refresh configuration removes it' ].
	aDecision := self decisionFor: anEntry.
	aDecision = #blocked
		ifTrue: [ ^ 'kept: a parent key in ' , aFile fileName , ' holds another kind of value' ].
	aDecision = #conflict
		ifTrue: [ ^ 'conflict: the folder sets '
				, (self describe: (self overridingValueOf: anEntry)) ].
	aDecision = #write
		ifTrue: [ (aFile ownsUnchanged: anEntry) ifFalse: [ ^ 'not written yet' ].
			^ (aFile valueOf: anEntry) = anEntry value
				ifTrue: [ 'as ' , self writerName , ' wrote it' ]
				ifFalse: [ 'written by ' , self writerName , ' for another configuration' ] ].
	(self isToRestore: anEntry)
		ifTrue: [ ^ 'missing: removed since ' , self writerName
				, ' wrote it (Refresh configuration writes it again)' ].
	(aFile isChangedByTheUser: anEntry)
		ifTrue: [ ^ 'kept: changed to '
				, (GtLClaudeSettingsEntry textOf: (aFile valueOf: anEntry)) , ' since '
				, self writerName , ' wrote it' ].
	(self otherOwnerOf: anEntry)
		ifNotNil: [ :aRecord | ^ 'kept: written by ' , aRecord writtenByText ].
	^ (self folderValueOf: anEntry)
		ifNil: [ 'kept: removed since ' , self writerName , ' wrote it' ]
		ifNotNil: [ :aFound | 
			(anEntry agreesWith: aFound value)
				ifTrue: [ 'set in the folder already, in ' , (self fileAt: aFound key) fileName ]
				ifFalse: [ 'kept: the folder sets ' , (self describe: aFound) ] ]
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> listDecisionFor: aListEntry [
	^ ((self fileOf: aListEntry) canHoldList: aListEntry)
		ifTrue: [ #write ]
		ifFalse: [ #blocked ]
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> otherOwnerOf: anEntry [
	"Another writer's record of the folder that owns the entry's key: the first writer keeps a key two want."

	^ agentFolder otherRecords
		detect: [ :each | each ownsKey: anEntry keyText in: anEntry file ]
		ifNone: [ nil ]
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> overridingValueOf: anEntry [
	"A value the folder gives the key in the entry's file or in one Claude Code reads before it: the one that would win over the entry."

	| thePaths |
	thePaths := anEntry readOrder
			copyFrom: 1
			to: (anEntry readOrder indexOf: anEntry file).
	thePaths
		do: [ :aPath | 
			((self fileAt: aPath) userValueOf: (anEntry inFile: aPath))
				ifNotNil: [ :aValue | ^ aPath -> aValue ] ].
	^ nil
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> ownedRows [
	"File, key and state of every key the workbench owns in the folder, then of every list whose elements it added."

	^ (agentFolder settingsKeys associations
		flatCollect: [ :aFileRecords | 
			| aFile |
			aFile := self fileAt: aFileRecords key.
			aFileRecords value values
				collect: [ :aRecord | 
					| anEntry |
					anEntry := aFile entryOfRecord: aRecord.
					{aFile fileName.
						anEntry keyText.
						(aFile ownsUnchanged: anEntry)
							ifTrue: [ 'as ' , self writerName , ' wrote it' ]
							ifFalse: [ (aFile isRemovedByTheUser: anEntry)
									ifTrue: [ 'removed since ' , self writerName , ' wrote it' ]
									ifFalse: [ 'changed since ' , self writerName , ' wrote it' ] ]} ] ])
		, (agentFolder listElements associations
				flatCollect: [ :aFileRecords | 
					| aFile |
					aFile := self fileAt: aFileRecords key.
					aFileRecords value values
						collect: [ :aRecord | 
							{aFile fileName.
								('.' join: (aRecord at: 'keys')) , ' (list)'.
								aFile stateOfListRecord: aRecord} ] ])
]

{ #category : 'accessing' }
GtLClaudeFolderSettings >> readAll [
	"Reads every settings file, so that one that is not a JSON object is refused before anything is written."

	GtLClaudeSettingsEntry files do: [ :each | self fileAt: each ]
]

{ #category : 'initialization' }
GtLClaudeFolderSettings >> setAgentFolder: anAgentFolder [
	agentFolder := anAgentFolder.
	files := OrderedDictionary new
]

{ #category : 'reading' }
GtLClaudeFolderSettings >> stateOf: anEntry [
	"What the folder holds at the entry's key, from the decision the workbench takes for it."

	^ anEntry stateIn: self
]

{ #category : 'accessing' }
GtLClaudeFolderSettings >> writerName [
	^ agentFolder writerName
]

{ #category : 'deciding' }
GtLClaudeFolderSettings >> yields: anEntry [
	"The workbench owns the key, unchanged, but the folder now gives it in another file: the folder's value wins and the workbench's goes."

	^ ((self fileOf: anEntry) ownsUnchanged: anEntry)
		and: [ (self decisionFor: anEntry) ~= #write ]
]
