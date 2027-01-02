"
I am the folder an agent works in, with the manifests that say what each writer of its configuration owns.

Agent folders are shared by work sessions, edited by users and written by the workbench image and by agent images, so a writer may change only what it wrote. Each writer has a record ({{gtClass:GtLAgentFolderRecord}}) in one of my two manifests ({{gtClass:GtLAgentFolderManifest}}): the workbench image's .gtl-workbench.json ({{gtMethod:GtLAgentFolder>>#configuration}}, {{gtMethod:GtLAgentFolder>>#groupNamed:}}) and the agent images' .gtl-image-configuration.json ({{gtMethod:GtLAgentFolder>>#imageRecordFor:writer:}}, {{gtClass:GtLImageAgentFolderRecord}}).

Rules:
- Every change starts from the manifests on disk ({{gtMethod:GtLAgentFolder>>#updateManifest:}}): a manifest another writer saved since it was read, or one of a newer format, is never written over.
- A file or key the user changed after a writer wrote it is the user's: removing what a writer owns ({{gtMethod:GtLAgentFolder>>#releaseImageRecordsOf:}}) leaves it, and leaves what another record still owns.
- The manifest's configuration owner is the name of the work session that configured me first and a record of its folder configuration with digests in place of values and texts ({{gtMethod:GtLAgentSpec>>#folderConfigurationRecord}}) ({{gtMethod:GtLAgentFolder>>#isConfiguredLike:}}, {{gtMethod:GtLAgentFolder>>#configurationDifferencesFrom:}}); a Delete of that work session names one that stays ({{gtMethod:GtLAgentFolder>>#passConfigurationOwnerTo:}}); the last work session of a shared folder forgets it ({{gtMethod:GtLAgentFolder>>#forgetConfigurationOwner}}), so the next one configures me again.
- The trust entries the workbench added for me are recorded per trust file ({{gtMethod:GtLAgentFolder>>#trustsAdded}}), so a Delete removes an entry only where the workbench added it.
- The backups of the user's configuration are kept next to me ({{gtMethod:GtLAgentFolder>>#backupsDirectory}}), so they survive a Delete that keeps the folder.

I am in the agent-image package so that the agent image writes with the same rules; what needs a work session is added by the workbench image as extension methods. My views show what changed, the Claude settings keys each writer owns, and the manifest.
"
Class {
	#name : 'GtLAgentFolder',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'workbenchManifest',
		'imageManifest'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Agent',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLAgentFolder class >> directory: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'manifest' }
GtLAgentFolder class >> jsonFormat [
	<gtLJsonFormat: #durable>
	^ GtLFileFormat named: '.gtl-workbench.json' version: 1
]

{ #category : 'manifest' }
GtLAgentFolder class >> manifestFileName [
	^ '.gtl-workbench.json'
]

{ #category : 'accessing' }
GtLAgentFolder >> backupFiles [
	^ self backupsDirectory exists
		ifTrue: [ self backupsDirectory allFiles ]
		ifFalse: [ #() ]
]

{ #category : 'accessing' }
GtLAgentFolder >> backupsDirectory [
	"Next to the agent folder, so the backups survive Delete, which keeps the agent folder; Delete with agent folder removes both."

	^ directory parent / ('.' , directory basename , '.configuration-backups')
]

{ #category : 'accessing' }
GtLAgentFolder >> changeRows [
	"One row per file a writer of the folder wrote or merged (the configuration, each group, the agent image), then one per backup it keeps of the user's configuration: file, what was done, what it is now, who wrote it."

	^ (self records
		flatCollect: [ :aRecord | 
			(aRecord changeRows
				collect: [ :each | 
					{each first.
						each second.
						each third.
						aRecord writtenByText} ]) asArray ])
		, (self backupFiles
				collect: [ :each | 
					{each basename.
						'kept a backup'.
						each size printString , ' bytes'.
						'the workbench'} ])
]

{ #category : 'settings files' }
GtLAgentFolder >> claudeSettings [
	"The Claude settings as the configuration writes them; a group has its own (groupNamed:)."

	^ self configuration claudeSettings
]

{ #category : 'accessing' }
GtLAgentFolder >> claudeSettingsRows [
	"File, key, state and writer of every key and list each writer of the folder owns."

	^ self records
		flatCollect: [ :aRecord | 
			(aRecord claudeSettings ownedRows
				collect: [ :each | 
					{each first.
						each second.
						each third.
						aRecord writtenByText} ]) asArray ]
]

{ #category : 'records' }
GtLAgentFolder >> configuration [
	"What the configuration of the work sessions on this folder owns here, at the top level of the manifest."

	^ GtLAgentFolderRecord
		folder: self
		name: 'configuration'
		sectionKeys: #()
]

{ #category : 'accessing' }
GtLAgentFolder >> configurationOwner [
	"The digest of the configuration that the work session that configured this folder had; nil when no work session configured it."

	^ self configurationOwnerRecord
		ifNotNil: [ :anOwner | anOwner at: 'digest' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLAgentFolder >> configurationOwnerName [
	"The name of the work session that configured me, or nil."

	^ self configurationOwnerRecord
		ifNotNil: [ :anOwner | anOwner at: 'workSession' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLAgentFolder >> configurationOwnerRecord [
	"The scheme and the digest of the configuration that configured me."

	^ self manifest at: 'configurationOwner' ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLAgentFolder >> configurationOwnerScheme [
	^ self configurationOwnerRecord
		ifNotNil: [ :anOwner | anOwner at: 'scheme' ifAbsent: [ nil ] ]
]

{ #category : 'accessing' }
GtLAgentFolder >> directory [
	^ directory
]

{ #category : 'settings files' }
GtLAgentFolder >> effectiveSettingTextAt: theKeys [
	"What Claude Code reads at the key path of the folder's settings files, as text: not set, or unreadable with the reason."

	^ [ (self claudeSettings
		effectiveValueOf: (GtLClaudeSettingsEntry
				inFile: GtLClaudeSettingsEntry localFile
				keys: theKeys
				value: nil
				from: 'the agent folder'))
		ifNil: [ 'not set' ]
		ifNotNil: [ :aFound | GtLClaudeSettingsEntry textOf: aFound value ] ]
		on: Error
		do: [ :anError | 'unreadable: ' , anError messageText ]
]

{ #category : 'manifest' }
GtLAgentFolder >> forgetConfigurationOwner [
	"No work session configures me any more: the next one that starts its agent here configures me again (beConfiguredBy:), also with another folder configuration."

	self
		updateManifest: [ self manifest removeKey: 'configurationOwner' ifAbsent: [ nil ] ]
]

{ #category : 'records' }
GtLAgentFolder >> forgetImageRecord: anImageRecord [
	(self imageManifest dictionary at: 'records' ifAbsent: [ Dictionary new ])
		removeKey: anImageRecord name
		ifAbsent: [ nil ]
]

{ #category : 'manifest' }
GtLAgentFolder >> forgetTrustAddedIn: aFile [
	self
		updateManifest: [ | theRest |
			theRest := (self trustsAdded
					reject: [ :each | (each at: 'file') = aFile fullName ]) asArray.
			theRest
				ifEmpty: [ self manifest removeKey: 'trustsAdded' ifAbsent: [ nil ] ]
				ifNotEmpty: [ self manifest at: 'trustsAdded' put: theRest ] ]
]

{ #category : 'records' }
GtLAgentFolder >> groupNamed: aName [
	"What one writer besides the configuration owns here, in groups.<name> of the manifest."

	^ GtLAgentFolderRecord
		folder: self
		name: aName
		sectionKeys: {'groups'.
				aName}
]

{ #category : 'records' }
GtLAgentFolder >> groupNames [
	^ (self manifest at: 'groups' ifAbsent: [ OrderedDictionary new ]) keys asArray
]

{ #category : 'views' }
GtLAgentFolder >> gtChangesFor: aView [
	<gtView>
	^ aView columnedList
		title: 'What changed';
		priority: 5;
		question: 'What changed in this agent folder: which files did the workbench or the agent image write or merge, are they still as written, and which backups of the user''s configuration does the workbench keep?';
		items: [ self changeRows ];
		column: 'File'
			text: [ :each | each first ]
			width: 260;
		column: 'Done'
			text: [ :each | each second ]
			width: 150;
		column: 'Now' text: [ :each | each third ];
		column: 'Written by'
			text: [ :each | each fourth ]
			width: 330
]

{ #category : 'views' }
GtLAgentFolder >> gtClaudeSettingsFor: aView [
	<gtView>
	(self records
		allSatisfy: [ :each | each settingsKeys isEmpty and: [ each listElements isEmpty ] ])
		ifTrue: [ ^ aView empty ].
	^ aView columnedList
		title: 'Claude settings';
		priority: 7;
		question: 'Which keys and list elements of this folder''s Claude settings files does each writer own (the configuration, a group, the agent image), and does each still hold what it wrote?';
		items: [ [ self claudeSettingsRows ]
				on: Error
				do: [ :anError | 
					{{'?'.
							'cannot be read'.
							anError messageText.
							''}} ] ];
		column: 'File'
			text: [ :each | each first ]
			width: 190;
		column: 'Key'
			text: [ :each | each second ]
			width: 280;
		column: 'Now' text: [ :each | each third ];
		column: 'Written by'
			text: [ :each | each fourth ]
			width: 330
]

{ #category : 'gt-extensions' }
GtLAgentFolder >> gtManifestFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Manifest';
		priority: 10;
		question: 'Who owns the configuration, did we add the trust, what does each writer of the folder (the configuration, each group, each agent image record) own (files, Claude settings keys and list elements), and when and with what did each agent image write last?';
		items: [ self manifestRows ];
		column: 'Entry' text: [ :each | each key ];
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'manifest' }
GtLAgentFolder >> imageManifest [
	"The agent image's manifest, with one record per work session and writer (GtLImageAgentFolderRecord)."

	^ imageManifest
		ifNil: [ imageManifest := GtLAgentFolderManifest
					file: directory / GtLImageAgentFolderRecord fileName
					format: GtLImageAgentFolderRecord jsonFormat
					sections: #('records') ]
]

{ #category : 'records' }
GtLAgentFolder >> imageRecordFor: aWorkSessionName writer: aWriterType [
	"What one writer of one work session's agent image owns here: each plans with its own record, and what another one owns is not its own."

	^ GtLImageAgentFolderRecord
		folder: self
		key: aWorkSessionName , '/' , aWriterType
]

{ #category : 'records' }
GtLAgentFolder >> imageRecords [
	^ self imageRecordsDictionary keys asArray
		collect: [ :each | GtLImageAgentFolderRecord folder: self key: each ]
]

{ #category : 'records' }
GtLAgentFolder >> imageRecordsDictionary [
	"Key -> record of the agent image's manifest as read, or as a write in progress made it; none without the file."

	^ (self imageManifest isRead or: [ self imageManifest exists ])
		ifTrue: [ self imageManifest dictionary
				at: 'records'
				ifAbsent: [ OrderedDictionary new ] ]
		ifFalse: [ OrderedDictionary new ]
]

{ #category : 'records' }
GtLAgentFolder >> imageRecordsOf: aWorkSessionName [
	^ self imageRecords select: [ :each | each workSessionName = aWorkSessionName ]
]

{ #category : 'testing' }
GtLAgentFolder >> isCreatedByWorkbench [
	^ self manifest at: 'createdByWorkbench' ifAbsent: [ false ]
]

{ #category : 'records' }
GtLAgentFolder >> listElements [
	"Per Claude settings file, the lists the configuration added elements to; reading them changes nothing."

	^ self configuration listElements
]

{ #category : 'manifest' }
GtLAgentFolder >> manifest [
	^ self workbenchManifest dictionary
]

{ #category : 'manifest' }
GtLAgentFolder >> manifestFile [
	^ directory / self class manifestFileName
]

{ #category : 'testing' }
GtLAgentFolder >> manifestProblem [
	"Why the workbench cannot use my .gtl-workbench.json, or nil: it cannot be read, or it is of a newer format that this code does not write over."

	^ [ self workbenchManifest readOnlyProblem ]
		on: Error
		do: [ :anError | self class manifestFileName , ' cannot be read: ' , anError messageText ]
]

{ #category : 'accessing' }
GtLAgentFolder >> manifestRows [
	"The folder's facts, then per record its files, settings keys and lists, prefixed by the record's name, then when and by what each agent image record was written."

	^ {'Created by the workbench' -> (GtLViewText of: self isCreatedByWorkbench).
		'Configuration owner' -> (self configurationOwner ifNil: [ 'none' ]).
		'Trust added by us in'
			-> (self trustsAdded
					ifEmpty: [ 'none' ]
					ifNotEmpty: [ :theRecords | ', ' join: (theRecords collect: [ :each | each at: 'file' ]) ])}
		, (self records
				flatCollect: [ :aRecord | 
					((aRecord dictionary at: 'files' ifAbsent: [ Dictionary new ]) associations
						collect: [ :each | (aRecord name , ': file ' , each key) -> each value ])
						, (aRecord settingsKeys associations
								flatCollect: [ :aFile | 
									aFile value keys
										collect: [ :aKey | (aRecord name , ': key ' , aFile key , ' ' , aKey) -> 'owned' ] ])
						, (aRecord listElements associations
								flatCollect: [ :aFile | 
									aFile value associations
										collect: [ :each | 
											(aRecord name , ': list ' , aFile key , ' ' , each key)
												-> ((each value at: 'digests') size printString , ' elements') ] ])
						, aRecord writtenRows ])
]

{ #category : 'manifest' }
GtLAgentFolder >> manifestSectionAt: theKeys [
	"The dictionary at the key path of my manifest, made when absent: the section of one of my records."

	^ self workbenchManifest sectionAt: theKeys
]

{ #category : 'records' }
GtLAgentFolder >> ownedFiles [
	^ self configuration ownedFiles
]

{ #category : 'manifest' }
GtLAgentFolder >> passConfigurationOwnerTo: aWorkSessionName [
	"The work session that configured me goes while aWorkSessionName, which shares my folder configuration, stays: it is named as the one that configured me, so that no text names a deleted work session."

	self
		updateManifest: [ (self manifest at: 'configurationOwner' ifAbsent: [ nil ])
				ifNotNil: [ :anOwner | anOwner at: 'workSession' put: aWorkSessionName ] ]
]

{ #category : 'printing' }
GtLAgentFolder >> printOn: aStream [
	aStream
		nextPutAll: 'Agent folder ';
		nextPutAll: directory fullName
]

{ #category : 'manifest' }
GtLAgentFolder >> recordTrustAddedIn: aFile appending: aTextOrNil [
	"The workbench added the trust entry of this folder to aFile; aTextOrNil is what it appended when only that is to be removed again (Codex)."

	self
		updateManifest: [ | aRecord |
			aRecord := OrderedDictionary new
					at: 'file' put: aFile fullName;
					yourself.
			aTextOrNil ifNotNil: [ aRecord at: 'added' put: aTextOrNil ].
			self manifest
				at: 'trustsAdded'
				put: ((self trustsAdded reject: [ :each | (each at: 'file') = aFile fullName ])
						copyWith: aRecord) asArray ]
]

{ #category : 'records' }
GtLAgentFolder >> records [
	"Every writer's record: the configuration's, each group's, then each of the agent images', each in the order of its name (the manifest's keys are sorted)."

	^ {self configuration}
		, (self groupNames collect: [ :each | self groupNamed: each ])
		, self imageRecords
]

{ #category : 'removing' }
GtLAgentFolder >> releaseImageRecordsOf: aWorkSessionName [
	"A work session leaving a folder another one keeps: what its agent image wrote, nobody changed and no other record owns goes, and its records with it; a settings file they created goes to a record that stays. Answers the relative paths touched. An image manifest of a newer format is another writer's: nothing is touched."

	| theTouched |
	self rereadManifest.
	self imageManifest readOnlyProblem
		ifNotNil: [ :aProblem | ^ self error: 'what the agent image wrote is kept: ' , aProblem ].
	theTouched := OrderedCollection new.
	(self imageRecordsOf: aWorkSessionName)
		do: [ :each | 
			theTouched addAll: each removeOwnedFiles.
			each handOverCreatedSettingsFiles.
			each forget ].
	self saveImageManifest.
	self saveManifest.
	^ theTouched asArray
]

{ #category : 'writing' }
GtLAgentFolder >> replaceJsonAt: theKeys in: aRelativePath with: aValue [
	^ self configuration
		replaceJsonAt: theKeys
		in: aRelativePath
		with: aValue
]

{ #category : 'manifest' }
GtLAgentFolder >> rereadManifest [
	"The next question reads the manifests from disk again: another writer may have saved them since."

	workbenchManifest := nil.
	imageManifest := nil
]

{ #category : 'manifest' }
GtLAgentFolder >> saveImageManifest [
	"A record that owns nothing goes; with none left the file goes."

	| theRecords |
	theRecords := self imageManifest dictionary
			at: 'records'
			ifAbsentPut: [ OrderedDictionary new ].
	(self imageRecords select: [ :each | each isEmpty ])
		do: [ :each | theRecords removeKey: each name ].
	theRecords isEmpty
		ifTrue: [ ^ self imageManifest exists ifTrue: [ self imageManifest delete ] ].
	self imageManifest save
]

{ #category : 'manifest' }
GtLAgentFolder >> saveManifest [
	"Never over the manifest of a newer workbench, nor over one another writer saved since I read it (updateManifest: reads it again first). A group that owns nothing any more goes."

	self manifest.
	(self groupNames select: [ :each | (self groupNamed: each) isEmpty ])
		do: [ :each | (self manifest at: 'groups') removeKey: each ].
	(self manifest at: 'groups' ifAbsent: [ nil ])
		ifNotNil: [ :theGroups | theGroups ifEmpty: [ self manifest removeKey: 'groups' ] ].
	self workbenchManifest save
]

{ #category : 'initialization' }
GtLAgentFolder >> setDirectory: aDirectory [
	directory := aDirectory
]

{ #category : 'records' }
GtLAgentFolder >> settingsKeys [
	"Per Claude settings file, the keys the configuration owns (GtLAgentFolderRecord); reading them changes nothing."

	^ self configuration settingsKeys
]

{ #category : 'records' }
GtLAgentFolder >> settingsKeysForWriting [
	^ self configuration settingsKeysForWriting
]

{ #category : 'accessing' }
GtLAgentFolder >> stateOfOwnedFile: aRelativePath [
	"As the record that owns the file says: the agent image's record for a file it writes, else the configuration's."

	^ (self records
		detect: [ :each | each ownsFile: aRelativePath ]
		ifNone: [ self configuration ]) stateOfOwnedFile: aRelativePath
]

{ #category : 'accessing' }
GtLAgentFolder >> stateOfSettingsEntry: anEntry [
	"As the record that owns the entry's key says: the agent image's record for a key it writes, else the configuration's."

	^ (self records
		detect: [ :each | each ownsKey: anEntry keyText in: anEntry file ]
		ifNone: [ self configuration ]) stateOfSettingsEntry: anEntry
]

{ #category : 'testing' }
GtLAgentFolder >> trustAddedByWorkbench [
	^ self trustsAdded notEmpty
]

{ #category : 'accessing' }
GtLAgentFolder >> trustAddedIn: aFile [
	"The record of the trust entry the workbench added for me in aFile, or nil when it added none there."

	^ self trustsAdded
		detect: [ :each | (each at: 'file') = aFile fullName ]
		ifNone: [ nil ]
]

{ #category : 'accessing' }
GtLAgentFolder >> trustsAdded [
	"The trust entries the workbench added for me, one per trust file (a Claude folder's .claude.json, a Codex home's config.toml): the file's path and, for Codex, the text it appended."

	^ self manifest at: 'trustsAdded' ifAbsent: [ #() ]
]

{ #category : 'manifest' }
GtLAgentFolder >> updateManifest: aBlock [
	"A read-modify-write of the manifest: it is read from disk again, aBlock changes it (through my records), and it is saved. Answers what aBlock answers."

	| aResult |
	self rereadManifest.
	aResult := aBlock value.
	self saveManifest.
	^ aResult
]

{ #category : 'manifest' }
GtLAgentFolder >> workbenchManifest [
	^ workbenchManifest
		ifNil: [ workbenchManifest := GtLAgentFolderManifest
					file: self manifestFile
					format: self class jsonFormat
					sections: #('files') ]
]

{ #category : 'writing' }
GtLAgentFolder >> writeOwnedFile: aRelativePath contents: aString [
	^ self configuration writeOwnedFile: aRelativePath contents: aString
]

{ #category : 'writing' }
GtLAgentFolder >> writeSettingsEntries: theEntries [
	^ self configuration writeSettingsEntries: theEntries
]
