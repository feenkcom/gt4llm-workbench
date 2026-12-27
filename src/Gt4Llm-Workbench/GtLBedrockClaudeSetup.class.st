"
I am Bedrock, the Claude settings type that runs Claude Code through Amazon Bedrock by writing the Bedrock settings into the agent folder.

I write, as keys the workbench owns in .claude/settings.local.json (or .claude/settings.json, {{gtMethod:GtLBedrockClaudeSetup>>#settingsFile:}}), CLAUDE_CODE_USE_BEDROCK, AWS_PROFILE, AWS_REGION, the model id of each model family (`ANTHROPIC_DEFAULT_<FAMILY>_MODEL`) and awsAuthRefresh, the command that refreshes the AWS login ({{gtMethod:GtLBedrockClaudeSetup>>#settingsEntries}}). So Claude Code started in that folder, by the workbench or by hand, reaches Bedrock without any variable of the workbench image. A key the folder sets itself is kept, and a folder that turns Bedrock off is refused.

Where my values come from ({{gtMethod:GtLBedrockClaudeSetup>>#completeIn:}}): what the request set, else the workbench's Bedrock settings, else the agent home's ~/.aws/config ({{gtClass:GtLAwsConfiguration}}), and for each family without an id the cross-region id of my region ({{gtMethod:GtLBedrockClaudeSetup class>>#modelIdsForRegion:}}). The user settings of the Claude folder are never read for them, though a region they give counts for the check that Claude Code has one. When the profile or the region changes, the values that followed the old one follow the change; typed values stay.

Claude Code needs a region: without one the request is refused, while a missing profile is only a note. {{gtMethod:GtLBedrockClaudeSetup class>>#claudeSettingsIn:}} reads the Bedrock settings of a folder Claude Code already runs through Bedrock in, for Import. I offer no login.
"
Class {
	#name : 'GtLBedrockClaudeSetup',
	#superclass : 'GtLAbstractBedrockClaudeSetup',
	#instVars : [
		'modelIds',
		'authRefreshCommand',
		'settingsFile',
		'takenFromAwsConfiguration'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'import' }
GtLBedrockClaudeSetup class >> claudeSettingsIn: aFileOrFolder [
	"The env and awsAuthRefresh Claude Code reads in a folder (or its .claude folder, or one settings file), as it merges .claude/settings.json and .claude/settings.local.json, the local one winning."

	| theFiles theSettings aFolder |
	aFileOrFolder exists
		ifFalse: [ self error: aFileOrFolder fullName , ' does not exist' ].
	aFileOrFolder isFile
		ifTrue: [ theFiles := {aFileOrFolder} ]
		ifFalse: [ aFolder := aFileOrFolder basename = '.claude'
					ifTrue: [ aFileOrFolder parent ]
					ifFalse: [ aFileOrFolder ].
			theFiles := {GtLClaudeSettingsEntry projectFile.
					GtLClaudeSettingsEntry localFile}
					collect: [ :aPath | aFolder resolveString: aPath ] ].
	theSettings := OrderedDictionary new.
	theFiles
		do: [ :aFile | 
			(aFile exists and: [ aFile contents trimBoth notEmpty ])
				ifTrue: [ | aJson |
					aJson := (GtLAtomicFile on: aFile) readJson.
					aJson isDictionary
						ifTrue: [ (aJson at: 'env' ifAbsent: [ nil ])
								ifNotNil: [ :anEnvironment | 
									anEnvironment isDictionary
										ifTrue: [ (theSettings at: 'env' ifAbsentPut: [ OrderedDictionary new ])
												addAll: anEnvironment ] ].
							(aJson at: 'awsAuthRefresh' ifAbsent: [ nil ])
								ifNotNil: [ :aCommand | theSettings at: 'awsAuthRefresh' put: aCommand ] ] ] ].
	^ theSettings
]

{ #category : 'form' }
GtLBedrockClaudeSetup class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'Bedrock'
]

{ #category : 'import' }
GtLBedrockClaudeSetup class >> fromClaudeSettings: aDictionary [
	"The Bedrock part of a Claude settings dictionary."

	| aSetup anEnvironment |
	aSetup := self new.
	self settingsKeys
		do: [ :each | 
			aSetup
				perform: each key asMutator
				with: (each value
						inject: aDictionary
						into: [ :aContainer :aKey | 
							aContainer isDictionary
								ifTrue: [ aContainer at: aKey ifAbsent: [ nil ] ]
								ifFalse: [ nil ] ]) ].
	anEnvironment := aDictionary at: 'env' ifAbsent: [ Dictionary new ].
	anEnvironment isDictionary ifFalse: [ ^ aSetup ].
	aSetup
		modelIds: (self modelFamilies
				inject: OrderedDictionary new
				into: [ :theIds :aFamily | 
					(anEnvironment at: (self modelVariableFor: aFamily) ifAbsent: [ nil ])
						ifNotNil: [ :anId | theIds at: aFamily put: anId ].
					theIds ]).
	^ aSetup
]

{ #category : 'persistence' }
GtLBedrockClaudeSetup class >> jsonType [
	^ 'bedrock'
]

{ #category : 'models' }
GtLBedrockClaudeSetup class >> modelIdsForRegion: aRegionOrNil [
	"The cross-region inference profile of each family for a region: eu.…, us.…, us-gov.… or apac.… after the region's geography, global.… elsewhere; Fable through global. (Checked live in eu-central-1 for each family, 2026-12-09.)"

	| aGeography theIds |
	aRegionOrNil ifNil: [ ^ OrderedDictionary new ].
	aGeography := (aRegionOrNil beginsWith: 'us-gov-')
			ifTrue: [ 'us-gov' ]
			ifFalse: [ (aRegionOrNil beginsWith: 'eu-')
					ifTrue: [ 'eu' ]
					ifFalse: [ (aRegionOrNil beginsWith: 'us-')
							ifTrue: [ 'us' ]
							ifFalse: [ (aRegionOrNil beginsWith: 'ap-') ifTrue: [ 'apac' ] ifFalse: [ 'global' ] ] ] ].
	theIds := OrderedDictionary new.
	theIds
		at: 'opus' put: aGeography , '.anthropic.claude-opus-5-5';
		at: 'sonnet' put: aGeography , '.anthropic.claude-sonnet-5-5';
		at: 'haiku' put: aGeography , '.anthropic.claude-haiku-5-5';
		at: 'fable' put: 'global.anthropic.claude-fable-5-2'.
	^ theIds
]

{ #category : 'models' }
GtLBedrockClaudeSetup class >> modelIdsFromText: aString [
	"family=id pairs separated by commas, as the form and the Settings view show them."

	| theIds |
	theIds := OrderedDictionary new.
	((aString ifNil: [ '' ]) substrings: ',')
		do: [ :aPart | 
			| aPair |
			aPair := aPart trimBoth splitOn: $=.
			(aPair size = 2 and: [ self modelFamilies includes: aPair first trimBoth ])
				ifFalse: [ self
						error: 'expected family=id pairs separated by commas, the families being '
								, (', ' join: self modelFamilies) ].
			theIds at: aPair first trimBoth put: aPair second trimBoth ].
	^ self normalizedModelIds: theIds
]

{ #category : 'models' }
GtLBedrockClaudeSetup class >> normalizedModelIds: aDictionary [
	"The ids of the known families, in their order; an empty id means none."

	| theIds |
	theIds := OrderedDictionary new.
	aDictionary ifNil: [ ^ theIds ].
	self modelFamilies
		do: [ :aFamily | 
			(aDictionary at: aFamily ifAbsent: [ nil ])
				ifNotNil: [ :anId | anId trimBoth ifNotEmpty: [ :aTrimmed | theIds at: aFamily put: aTrimmed ] ] ].
	^ theIds
]

{ #category : 'settings files' }
GtLBedrockClaudeSetup class >> settingsKeys [
	"Each value of mine and the key path Claude Code reads it from: settingsEntries writes them, fromClaudeSettings: reads them back."

	^ {#awsProfile -> #('env' 'AWS_PROFILE').
		#awsRegion -> #('env' 'AWS_REGION').
		#authRefreshCommand -> #('awsAuthRefresh')}
]

{ #category : 'models' }
GtLBedrockClaudeSetup class >> textOfModelIds: aDictionary [
	^ ', '
		join: ((self normalizedModelIds: aDictionary) associations
				collect: [ :each | each key , '=' , each value ])
]

{ #category : 'settings files' }
GtLBedrockClaudeSetup class >> textOfSettingsKey: aSelector [
	aSelector = #awsProfile ifTrue: [ ^ 'profile' ].
	aSelector = #awsRegion ifTrue: [ ^ 'region' ].
	^ 'login refresh'
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> authRefreshCommand [
	^ authRefreshCommand
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> authRefreshCommand: aStringOrNil [
	authRefreshCommand := (aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
			ifFalse: [ aStringOrNil trimBoth ]
]

{ #category : 'editing' }
GtLBedrockClaudeSetup >> changeAwsProfileTo: aStringOrNil in: aWorkbench [
	"The region and login refresh follow the new profile in the AWS configuration, unless they are not the old profile's: then they were typed."

	| anAws anOld |
	anAws := aWorkbench awsConfiguration.
	anOld := awsProfile.
	self awsProfile: aStringOrNil.
	(awsRegion isNil or: [ awsRegion = (anAws regionOf: anOld) ])
		ifTrue: [ (anAws regionOf: awsProfile)
				ifNotNil: [ :aRegion | self changeAwsRegionTo: aRegion in: aWorkbench ] ].
	(authRefreshCommand isNil
		or: [ authRefreshCommand = (anAws loginRefreshCommandFor: anOld) ])
		ifTrue: [ self authRefreshCommand: (anAws loginRefreshCommandFor: awsProfile) ]
]

{ #category : 'editing' }
GtLBedrockClaudeSetup >> changeAwsRegionTo: aStringOrNil in: aWorkbench [
	"The model ids that are the old region's follow the new region; ids set otherwise stay."

	| theOld theNew |
	theOld := self class modelIdsForRegion: awsRegion.
	self awsRegion: aStringOrNil.
	theNew := self class modelIdsForRegion: awsRegion.
	theNew ifEmpty: [ ^ self ].
	self
		modelIds: (self modelIds associations
				inject: OrderedDictionary new
				into: [ :theIds :each | 
					theIds
						at: each key
							put: ((theOld at: each key ifAbsent: [ nil ]) = each value
									ifTrue: [ theNew at: each key ]
									ifFalse: [ each value ]);
						yourself ])
]

{ #category : 'initialization' }
GtLBedrockClaudeSetup >> completeIn: aWorkbench [
	"The workbench's Bedrock settings first; for what they leave: the agent home's AWS configuration (the profile, its region and SSO login), and for each model family without an id, the id of my region. The user settings of my Claude folder are not read: that folder is the user's own, though the region check counts what it gives (isAwsValue:givenIn:folder:)."

	| anAws |
	self fillFrom: aWorkbench settings bedrockSetup.
	anAws := aWorkbench awsConfiguration bedrockSetupFor: awsProfile.
	takenFromAwsConfiguration := OrderedCollection new.
	self class settingsKeys
		do: [ :each | 
			((self perform: each key) isNil and: [ (anAws perform: each key) notNil ])
				ifTrue: [ self perform: each key asMutator with: (anAws perform: each key).
					takenFromAwsConfiguration add: each key ] ].
	self modelIds: self modelIdsCompletedByTheRegion
]

{ #category : 'initialization' }
GtLBedrockClaudeSetup >> fillFrom: aBedrockSetup [
	"Every value I lack becomes the one of aBedrockSetup."

	self class settingsKeys
		do: [ :each | 
			(self perform: each key)
				ifNil: [ self perform: each key asMutator with: (aBedrockSetup perform: each key) ] ].
	self modelIds ifEmpty: [ self modelIds: aBedrockSetup modelIds ]
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> formChoice [
	^ #bedrock
]

{ #category : 'printing' }
GtLBedrockClaudeSetup >> formSummary [
	^ 'Bedrock · ' , (awsProfile ifNil: [ 'no AWS profile' ]) , ' · '
		, (awsRegion ifNil: [ 'no region' ])
]

{ #category : 'testing' }
GtLBedrockClaudeSetup >> hasValues [
	^ (self class settingsKeys
		anySatisfy: [ :each | (self perform: each key) notNil ])
		or: [ self modelIds notEmpty ]
]

{ #category : 'validating' }
GtLBedrockClaudeSetup >> isAwsValue: aSelector givenIn: aWorkbench folder: anAgentFolderOrNil [
	"Claude Code gets it from me, from the agent folder's own settings, or from the user settings of its Claude folder."

	| theKeys anEntry |
	(self perform: aSelector) ifNotNil: [ ^ true ].
	theKeys := (self class settingsKeys detect: [ :each | each key = aSelector ])
			value.
	anEntry := self settingsEntryAt: theKeys value: nil.
	(anEntry valueIn: (self userSettingsIn: aWorkbench)) ifNotNil: [ ^ true ].
	anAgentFolderOrNil ifNil: [ ^ false ].
	^ ([ anAgentFolderOrNil claudeSettings folderValueOf: anEntry ]
		on: Error
		do: [ :anError | nil ]) notNil
]

{ #category : 'printing' }
GtLBedrockClaudeSetup >> missingAwsValueText [
	^ 'none'
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> modelId: anIdOrNil for: aFamily [
	| theIds |
	theIds := self modelIds copy.
	anIdOrNil
		ifNil: [ theIds removeKey: aFamily ifAbsent: [ nil ] ]
		ifNotNil: [ theIds at: aFamily put: anIdOrNil ].
	self modelIds: theIds
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> modelIds [
	^ modelIds ifNil: [ OrderedDictionary new ]
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> modelIds: aDictionary [
	modelIds := self class normalizedModelIds: aDictionary
]

{ #category : 'private' }
GtLBedrockClaudeSetup >> modelIdsCompletedByTheRegion [
	"Per family: my id, else my region's."

	| theIds |
	theIds := (self class modelIdsForRegion: awsRegion) copy.
	theIds addAll: self modelIds.
	^ self class normalizedModelIds: theIds
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> modelIdsText [
	^ self class textOfModelIds: self modelIds
]

{ #category : 'validating' }
GtLBedrockClaudeSetup >> notesIn: aWorkbench folder: anAgentFolderOrNil [
	"Notes, not refusals: the AWS SDK may find credentials elsewhere, and a login refresh command may name a profile on purpose."

	| theNotes |
	theNotes := OrderedCollection new.
	(self
		isAwsValue: #awsProfile
		givenIn: aWorkbench
		folder: anAgentFolderOrNil)
		ifFalse: [ theNotes
				add: 'no AWS profile (none in ' , aWorkbench awsConfiguration fileDescription
						, ' or the workbench''s Bedrock settings): Claude Code uses the AWS SDK''s default credentials' ].
	(awsProfile notNil
		and: [ authRefreshCommand notNil
				and: [ (authRefreshCommand includesSubstring: '--profile')
						and: [ (authRefreshCommand includesSubstring: '--profile ' , awsProfile) not ] ] ])
		ifTrue: [ theNotes
				add: 'the AWS login refresh command names another profile than ' , awsProfile ].
	^ theNotes asArray
]

{ #category : 'printing' }
GtLBedrockClaudeSetup >> originTextIn: aWorkbench [
	"Where my values come from, as the form says it after Load or Import."

	| theTaken |
	theTaken := self takenFromAwsConfiguration.
	^ 'profile ' , (awsProfile ifNil: [ 'none' ]) , ', region '
		, (awsRegion ifNil: [ 'none' ])
		, (theTaken
				ifEmpty: [ '' ]
				ifNotEmpty: [ ' ('
						, (', ' join: (theTaken collect: [ :each | self class textOfSettingsKey: each ]))
						, ' from ' , aWorkbench awsConfiguration fileDescription , ')' ])
]

{ #category : 'copying' }
GtLBedrockClaudeSetup >> postCopy [
	super postCopy.
	modelIds := modelIds copy.
	takenFromAwsConfiguration := takenFromAwsConfiguration copy
]

{ #category : 'validating' }
GtLBedrockClaudeSetup >> problemsFor: aContext [
	(GtLClaudeSettingsEntry files includes: self settingsFile)
		ifFalse: [ ^ {'the Bedrock settings go into one of '
					, (', ' join: GtLClaudeSettingsEntry files) , ', not '
					, self settingsFile printString} ].
	^ super problemsFor: aContext
]

{ #category : 'validating' }
GtLBedrockClaudeSetup >> problemsIn: aWorkbench folder: anAgentFolderOrNil [
	"Claude Code needs a region for Bedrock and does not read it from the AWS configuration. Writing no Claude settings is named only where the workbench offers it."

	(self
		isAwsValue: #awsRegion
		givenIn: aWorkbench
		folder: anAgentFolderOrNil) ifTrue: [ ^ #() ].
	^ {'Claude Code through Bedrock needs an AWS region, and neither '
			, aWorkbench awsConfiguration fileDescription
			, ' nor the workbench''s Bedrock settings give one: type one here'
			, ((aWorkbench offersSetupTypeClass: GtLNoSettingsClaudeSetup)
					ifTrue: [ ', or choose ' , GtLNoSettingsClaudeSetup formLabel ]
					ifFalse: [ '' ])}
]

{ #category : 'converting' }
GtLBedrockClaudeSetup >> readSpecParameters: aDictionary [
	super readSpecParameters: aDictionary.
	self modelIds: (aDictionary at: 'modelIds' ifAbsent: [ nil ]).
	authRefreshCommand := aDictionary at: 'awsAuthRefresh' ifAbsent: [ nil ].
	settingsFile := aDictionary at: 'settingsFile' ifAbsent: [ nil ]
]

{ #category : 'settings files' }
GtLBedrockClaudeSetup >> settingsEntries [
	| theEntries |
	theEntries := OrderedCollection new.
	theEntries
		add: (self switchSettingsEntryAt: #('env' 'CLAUDE_CODE_USE_BEDROCK') on: true).
	self class settingsKeys
		do: [ :each | 
			(self perform: each key)
				ifNotNil: [ :aValue | theEntries add: (self settingsEntryAt: each value value: aValue) ] ].
	self modelIds
		keysAndValuesDo: [ :aFamily :anId | 
			theEntries
				add: (self
						settingsEntryAt: {'env'.
								self class modelVariableFor: aFamily}
						value: anId) ].
	^ theEntries asArray
]

{ #category : 'settings files' }
GtLBedrockClaudeSetup >> settingsFile [
	^ settingsFile ifNil: [ super settingsFile ]
]

{ #category : 'settings files' }
GtLBedrockClaudeSetup >> settingsFile: aRelativePath [
	"One of the folder's Claude settings files: .claude/settings.local.json (the default) or .claude/settings.json, which a project may commit."

	settingsFile := aRelativePath
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> shortLabel [
	^ 'Bedrock'
]

{ #category : 'accessing' }
GtLBedrockClaudeSetup >> takenFromAwsConfiguration [
	"Which of my values completeIn: took from the agent home's AWS configuration, to say so; not persisted."

	^ takenFromAwsConfiguration ifNil: [ #() ]
]

{ #category : 'validating' }
GtLBedrockClaudeSetup >> userSettingsIn: aWorkbench [
	"The user settings of the agent's Claude folder, which Claude Code reads below the agent folder's."

	| aFile |
	aFile := (claudeFolder
			ifNil: [ GtLClaudeFolder defaultDirectoryIn: aWorkbench agentHome ]
			ifNotNil: [ :aPath | aWorkbench agentHome fileSystem referenceTo: aPath ])
			/ 'settings.json'.
	^ [ (GtLAtomicFile on: aFile) readJson ifNil: [ Dictionary new ] ]
		on: Error
		do: [ :anError | Dictionary new ]
]

{ #category : 'converting' }
GtLBedrockClaudeSetup >> writeSpecParametersTo: aDictionary [
	super writeSpecParametersTo: aDictionary.
	aDictionary
		at: 'modelIds' put: self modelIds;
		at: 'awsAuthRefresh' put: authRefreshCommand;
		at: 'settingsFile' put: self settingsFile
]

{ #category : 'testing' }
GtLBedrockClaudeSetup >> writesBedrockSettings [
	^ true
]
