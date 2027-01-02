Extension { #name : 'GtLAgentFolder' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> beConfiguredBy: aWorkSession [
	"aWorkSession configures me: the manifest keeps its name, the digest of its folder configuration and the record that tells what differs (GtLAgentSpec>>#folderConfigurationRecord), with digests in place of values and texts, so that a request with another one is told what differs and from whom (configurationDifferencesFrom:)."

	| aSpec |
	aSpec := aWorkSession spec.
	self manifest
		at: 'configurationOwner'
		put: (OrderedDictionary new
				at: 'scheme' put: aSpec class configurationDigestScheme;
				at: 'digest' put: aSpec folderConfigurationDigest;
				at: 'workSession' put: aWorkSession name;
				at: 'configuration' put: aSpec agent folderConfigurationRecord;
				yourself)
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> configurationDifferencesFrom: aSpec [
	"The parts of the folder configuration in which aSpec differs from the one that configured me, as texts for people, with no digest and no value: the agent, the sign-in type and the names of the keys whose values differ, the MCP delivery into the folder, the Codex hooks, and the types of the configuration parts that differ. Both sides are records of GtLAgentSpec>>#folderConfigurationRecord. Empty when the manifest does not say, as for an owner of another digest scheme."

	| theirs mine theirAgent myAgent theTexts labelOf theirKeys myKeys theNames theTypes |
	theirs := self configurationOwnerRecord
			ifNotNil: [ :anOwner | anOwner at: 'configuration' ifAbsent: [ nil ] ].
	theirs ifNil: [ ^ #() ].
	mine := aSpec agent folderConfigurationRecord.
	labelOf := [ :aType | 
		(GtLCodingAgentKind formChoices
			detect: [ :each | each key asString = aType asString ]
			ifNone: [ nil ]) ifNil: [ aType asString ] ifNotNil: [ :each | each value ] ].
	theirAgent := (theirs at: 'agent' ifAbsent: [ nil ]) ifNil: [ Dictionary new ].
	myAgent := (mine at: 'agent') ifNil: [ Dictionary new ].
	(theirAgent at: 'type' ifAbsent: [ nil ])
		= (myAgent at: 'type' ifAbsent: [ nil ])
		ifFalse: [ ^ {'agent (' , (labelOf value: (theirAgent at: 'type' ifAbsent: [ 'none' ]))
					, ', not ' , (labelOf value: (myAgent at: 'type' ifAbsent: [ 'none' ]))
					, ')'} ].
	theTexts := OrderedCollection new.
	(theirAgent at: 'setup' ifAbsent: [ nil ])
		= (myAgent at: 'setup' ifAbsent: [ nil ])
		ifFalse: [ theTexts add: 'sign-in type' ]
		ifTrue: [ theirKeys := (theirAgent at: 'settingsKeys' ifAbsent: [ #() ]) asArray
					collect: [ :each | each asArray ].
			myKeys := (myAgent at: 'settingsKeys' ifAbsent: [ #() ]) asArray
					collect: [ :each | each asArray ].
			theNames := ((theirKeys reject: [ :each | myKeys includes: each ])
					, (myKeys reject: [ :each | theirKeys includes: each ])
					collect: [ :each | '.' join: (each at: 2) ]) asSet asSortedCollection
					asArray.
			theNames
				ifNotEmpty: [ theTexts add: 'sign-in keys (' , (', ' join: theNames) , ')' ] ].
	(theirAgent at: 'mcpDelivery' ifAbsent: [ nil ])
		= (myAgent at: 'mcpDelivery' ifAbsent: [ nil ])
		ifFalse: [ theTexts add: 'MCP delivery into the folder' ].
	(theirAgent at: 'writesHooks' ifAbsent: [ nil ])
		= (myAgent at: 'writesHooks' ifAbsent: [ nil ])
		ifFalse: [ theTexts add: 'Codex hooks' ].
	theTypes := ((theirs at: 'parts' ifAbsent: [ #() ]) , (mine at: 'parts')
			collect: [ :each | each at: 'type' ifAbsent: [ 'part' ] ]) asSet
			asSortedCollection asArray
			select: [ :aType | 
				| digestsOf |
				digestsOf := [ :theParts | 
					(theParts select: [ :each | (each at: 'type' ifAbsent: [ 'part' ]) = aType ])
						collect: [ :each | each at: 'digest' ifAbsent: [ nil ] ] ].
				(digestsOf value: (theirs at: 'parts' ifAbsent: [ #() ])) asArray
					~= (digestsOf value: (mine at: 'parts')) asArray ].
	theTypes
		ifNotEmpty: [ theTexts add: 'configuration parts (' , (', ' join: theTypes) , ')' ].
	^ theTexts asArray
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> isConfiguredLike: aSpec [
	"True when no work session configured me, or one whose folder configuration is aSpec's did; an owner of another digest scheme matches no configuration."

	self configurationOwnerRecord ifNil: [ ^ true ].
	^ self configurationOwnerScheme = aSpec class configurationDigestScheme
		and: [ self configurationOwner = aSpec folderConfigurationDigest ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> prepareFor: aWorkSession [
	"Starts from the manifest on disk: another work session on the folder may have saved it since this one read it. The agent image writes the configuration the workbench image rendered at every start; a shared or existing folder gets its render once, and again at Refresh configuration (GtLAgentFolderPolicy>>#writesConfigurationAtEveryStart)."

	| isNew |
	self rereadManifest.
	isNew := directory exists not.
	aWorkSession system host ensureFolder: directory.
	isNew ifTrue: [ self manifest at: 'createdByWorkbench' put: true ].
	(isNew not and: [ self configurationOwnerRecord notNil ])
		ifTrue: [ ^ 'reused, configured by '
				, (self configurationOwnerName ifNil: [ 'an earlier work session' ])
				, ': the agent image writes only what the folder lacks' ].
	self beConfiguredBy: aWorkSession.
	self saveManifest.
	^ (isNew ifTrue: [ 'created' ] ifFalse: [ 'kept the existing folder' ])
		, ': the configuration is '
		, aWorkSession agentFolderPolicy configurationUpdateText
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> removeEmptyAgentDirectoriesFor: aWorkSession [
	"The .claude and .codex folders in me that a Delete left empty go. Answers their names."

	^ (#('.claude' '.codex')
		select: [ :aName | 
			| aDirectory |
			aDirectory := directory / aName.
			(aDirectory isDirectory and: [ aDirectory children isEmpty ])
				ifTrue: [ aWorkSession system host deleteTree: aDirectory.
					true ]
				ifFalse: [ false ] ]) asArray
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> removeWorkbenchFilesFor: aWorkSession [
	"For a user's own folder after the last delete, from the manifest read at the guards: the keys and list elements the configuration owns in Claude settings files go unless the user changed them (a settings file that cannot be read keeps them, and the rest goes on), every group and agent image record loses what it owns, files the configuration wrote and the user did not change go, then a .claude or .codex folder left empty, then the manifests. A settings file the workbench created goes when it ends empty, whichever writer empties it. Answers the relative paths touched, and what was kept because it could not be read."

	| theTouched aConfiguration |
	theTouched := OrderedCollection new.
	aConfiguration := self configuration.
	[ (aConfiguration claudeSettings apply: #() restoringRemoved: false)
		do: [ :each | theTouched add: each path ] ]
		on: Error
		do: [ :anError | theTouched add: 'kept its Claude settings keys (' , anError messageText , ')' ].
	self groupNames
		do: [ :aName | 
			[ theTouched addAll: (self groupNamed: aName) removeOwnedFiles ]
				on: Error
				do: [ :anError | theTouched add: 'kept the files of ' , aName , ' (' , anError messageText , ')' ] ].
	(self imageManifest readOnlyProblem
		ifNil: [ self imageRecords ]
		ifNotNil: [ :aProblem | 
			theTouched add: 'kept what the agent images wrote (' , aProblem , ')'.
			#() ])
		do: [ :aRecord | 
			[ theTouched addAll: aRecord removeOwnedFiles ]
				on: Error
				do: [ :anError | 
					theTouched
						add: 'kept the files of ' , aRecord writtenByText , ' (' , anError messageText , ')' ] ].
	(self imageManifest exists and: [ self imageManifest readOnlyProblem isNil ])
		ifTrue: [ aWorkSession system host deleteTree: self imageManifest file.
			theTouched add: GtLImageAgentFolderRecord fileName ].
	aConfiguration ownedFiles copy
		keysAndValuesDo: [ :aPath :aDigest | 
			| aFile |
			aFile := directory resolveString: aPath.
			(aDigest ~= 'merged'
				and: [ aFile exists
						and: [ (GtLCanonicalJson digestOfText: aFile contents) = aDigest ] ])
				ifTrue: [ aWorkSession system host deleteTree: aFile.
					theTouched add: aPath ] ].
	theTouched addAll: (self removeEmptyAgentDirectoriesFor: aWorkSession).
	aWorkSession system host deleteTree: self manifestFile.
	self rereadManifest.
	theTouched add: self manifestFile basename.
	^ theTouched asSet asArray
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> renderedContentsOf: theParts for: anAgentKind in: aDatabase [
	"Relative path -> contents of the files theParts write, rendered into a scratch folder next to me, on the same file system, so sources resolve as they would here; an instructions page is read again. The instructions are written first (GtLAgentConfigurationPart class>>inWritingOrder:)."

	| aScratch aScratchFolder |
	aScratch := directory parent
			/ ('.' , directory basename , '.render-' , UUID new asString36).
	^ [ aScratchFolder := GtLAgentFolder directory: aScratch ensureCreateDirectory.
	(GtLAgentConfigurationPart inWritingOrder: theParts asArray)
		do: [ :each | (each resolvedIn: aDatabase) writeTo: aScratchFolder for: anAgentKind ].
	aScratchFolder ownedFiles keys
		inject: OrderedDictionary new
		into: [ :aDictionary :aPath | 
			aDictionary
				at: aPath put: (aScratch resolveString: aPath) contents;
				yourself ] ] ensure: [ aScratch ensureDeleteAll ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> sourceReferenceTo: aPath [
	"A file a configuration part copies into me (GtLCopiedFilesPart), on my own file system."

	^ directory fileSystem referenceTo: aPath
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> trustWith: aWorkSession [
	"The agent kind adds the trust entry and records in my manifest the trust file it added it to (recordTrustAddedIn:appending:)."

	^ [ aWorkSession spec agentKind trust: directory in: aWorkSession ]
		on: Error
		do: [ :anError | 'trust not added (best effort): ' , anError messageText ]
]
