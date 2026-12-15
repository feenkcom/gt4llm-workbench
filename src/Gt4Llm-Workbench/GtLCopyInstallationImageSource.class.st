"
I make the installation of a new work session from a copy of an existing installation that is not running: only its saved files are copied, never the unsaved state of a running image. My copy plan says which entries are copied (APFS clone with cp -c, else in chunks with byte progress), linked (shared on purpose, such as a Lepiter database) or linked file by file; pre-copy hooks of a profile run first (such as releasing file locks). The installation records the version of the copied files. Refresh copies again into a fresh image folder.
"
Class {
	#name : 'GtLCopyInstallationImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'path',
		'plan',
		'preCopyHooks',
		'timeout'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'form' }
GtLCopyInstallationImageSource class >> formLabel [
	<gtLWorkbenchFormChoice: 3>
	^ 'Copy of an installation'
]

{ #category : 'persistence' }
GtLCopyInstallationImageSource class >> jsonType [
	^ 'copyInstallation'
]

{ #category : 'instance creation' }
GtLCopyInstallationImageSource class >> path: aPathString [
	^ self new path: aPathString
]

{ #category : 'form' }
GtLCopyInstallationImageSource class >> useFormText: aString in: aRequest [
	aRequest useCopyOfInstallation: aString
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> addPreCopyHook: aPreCopyHook [
	preCopyHooks add: aPreCopyHook.
	^ aPreCopyHook
]

{ #category : 'steps' }
GtLCopyInstallationImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	| theEntries |
	preCopyHooks
		do: [ :each | 
			each
				addStepsTo: anOperation
				for: aWorkSession
				copying: self ].
	(anOperation
		addStep: 'Plan the copy'
		do: [ :aStep | theEntries := self planCopyFor: aWorkSession step: aStep ])
		intent: 'decides which entries of the installation are copied and which are linked'.
	(anOperation
		addStep: 'Copy files (APFS clone where possible)'
		do: [ :aStep | 
			GtLFileCopier new
				copyEntries: (theEntries select: [ :each | each isCopied ])
				to: aWorkSession installation directory
				for: aWorkSession
				timeout: timeout
				step: aStep ])
		intent: 'copies the copied entries into the installation folder; the source is only read'.
	(anOperation
		addStep: 'Link shared entries'
		do: [ :aStep | 
			self
				link: theEntries
				for: aWorkSession
				step: aStep ]) intent: 'links the shared entries to the source installation'.
	(anOperation
		addStep: 'Record version'
		do: [ :aStep | self recordVersionOf: aWorkSession step: aStep ])
		intent: 'records the version of the copied image'
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> buildKind [
	^ 'copy'
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> copiesThisManagerImage [
	^ path notNil and: [ self isManagerImageFolder: path ]
]

{ #category : 'code sync' }
GtLCopyInstallationImageSource >> defaultCodeSyncIn: aWorkbench [
	"A copy of this manager image gets the manager's code at every start, its unsaved changes too."

	^ self copiesThisManagerImage
		ifTrue: [ GtLPushCodeSync new ]
		ifFalse: [ super defaultCodeSyncIn: aWorkbench ]
]

{ #category : 'form' }
GtLCopyInstallationImageSource >> formCaption [
	^ self copiesThisManagerImage
		ifTrue: [ 'Copy of this manager image: its last saved files are copied, not what is unsaved; the default workbench of the copy starts inactive' ]
		ifFalse: [ 'Installation to copy (not running: its saved files are copied, its git repositories too)' ]
]

{ #category : 'form' }
GtLCopyInstallationImageSource >> formChoice [
	^ #copyOfInstallation
]

{ #category : 'form' }
GtLCopyInstallationImageSource >> formText [
	^ path ifNil: [ '' ]
]

{ #category : 'problems' }
GtLCopyInstallationImageSource >> freshRunningImageProblemIn: aSourceDirectory for: aWorkSession [
	^ self
		freshRunningImageProblemIn: aSourceDirectory
		with: aWorkSession environment processRunner
		exceptPid: aWorkSession environment platform currentProcessId
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> freshRunningImageProblemIn: aSourceDirectory with: aProcessRunner exceptPid: aPid [
	"The same query as a start: a live lock, or a VM whose arguments name the source's .image. This image (aPid) is no claim on its own folder: its copy is a copy of its saved files."

	^ (((GtLImageInstallation new directory: aSourceDirectory)
		liveClaimsWith: aProcessRunner) reject: [ :each | each value pid = aPid ])
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theClaims | 
			'an image runs from ' , aSourceDirectory fullName , ': '
				, theClaims first value printString , ' (from ' , theClaims first key
				, '): copy an installation that is not running' ]
]

{ #category : 'initialization' }
GtLCopyInstallationImageSource >> initialize [
	super initialize.
	plan := GtLCopyPlan plainGt.
	preCopyHooks := OrderedCollection new.
	timeout := 30 minutes
]

{ #category : 'validation' }
GtLCopyInstallationImageSource >> isManagerImageFolder: aPathString [
	"Resolved paths, never strings: '.', '..' and links name the same folder, a common prefix does not."

	^ (self resolvedPathOf: aPathString)
		= (self resolvedPathOf: FileLocator imageDirectory asFileReference fullName)
]

{ #category : 'refresh' }
GtLCopyInstallationImageSource >> keptOnRefresh [
	^ plan keptOnRefresh
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> label [
	^ path
		ifNil: [ 'copy of an installation (not chosen)' ]
		ifNotNil: [ 'copy of ' , path ]
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> link: theEntries for: aWorkSession step: aStep [
	| aLinkMaker aTarget theLinked thePerFile aFileCount |
	aLinkMaker := GtLLinkMaker new.
	aTarget := aWorkSession installation directory.
	theLinked := theEntries select: [ :each | each isLinked ].
	thePerFile := theEntries select: [ :each | each isLinkedPerFile ].
	theLinked
		do: [ :each | 
			aLinkMaker
				linkEntry: each
				into: aTarget
				for: aWorkSession ].
	aFileCount := thePerFile
			inject: 0
			into: [ :aSum :each | 
				aSum
					+ (aLinkMaker
							linkFilesOf: each
							into: aTarget
							for: aWorkSession) ].
	aStep
		progress: theLinked size + thePerFile size
		of: theLinked size + thePerFile size
		unit: #entries.
	aStep
		message: theLinked size printString , ' linked, ' , aFileCount printString
				, ' files linked one by one'
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> linksInto: aDirectory for: aWorkSession [
	| aSource |
	plan hasLinks ifFalse: [ ^ false ].
	aSource := self sourceDirectoryFor: aWorkSession.
	^ aSource = aDirectory or: [ aDirectory containsPath: aSource path ]
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> path [
	^ path
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> path: aPathString [
	path := aPathString
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> plan [
	^ plan
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> plan: aCopyPlan [
	plan := aCopyPlan
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> planCopyFor: aWorkSession step: aStep [
	"Fresh precondition: the source has no running image now, and the target starts empty (a retry or refresh replaces a partial copy)."

	| aSource theEntries |
	aSource := self sourceDirectoryFor: aWorkSession.
	(self freshRunningImageProblemIn: aSource for: aWorkSession)
		ifNotNil: [ :aProblem | self error: aProblem ].
	GtLSafeDeletion new deleteTree: aWorkSession installation directory.
	theEntries := plan entriesFrom: aSource.
	aStep
		message: (theEntries select: [ :each | each isCopied ]) size printString , ' copied, '
				, (theEntries select: [ :each | each isLinked ]) size printString
				, ' linked, '
				, (theEntries select: [ :each | each isLinkedPerFile ]) size printString
				, ' linked per file'.
	^ theEntries
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> preCopyHooks [
	^ preCopyHooks
]

{ #category : 'validation' }
GtLCopyInstallationImageSource >> problemsFor: aRequest [
	| aSource theProblems |
	path
		ifNil: [ ^ {'choose the installation to copy: a folder with a .image file'} ].
	aRequest ifNil: [ ^ #() ].
	aSource := aRequest workbench layout fileAt: path.
	(aSource exists and: [ (aSource filesMatching: '*.image') notEmpty ])
		ifFalse: [ ^ {'no .image file in ' , path} ].
	theProblems := OrderedCollection new.
	(self runningImageProblemIn: aSource of: aRequest workbench)
		ifNotNil: [ :aProblem | theProblems add: aProblem ].
	preCopyHooks do: [ :each | theProblems addAll: (each problemsFor: aRequest) ].
	^ theProblems asArray
]

{ #category : 'converting' }
GtLCopyInstallationImageSource >> readSpecParameters: aDictionary [
	path := aDictionary at: 'path' ifAbsent: [ nil ].
	plan := (aDictionary at: 'plan' ifAbsent: [ nil ])
			ifNil: [ plan ]
			ifNotNil: [ :aPlanDictionary | GtLCopyPlan fromSpecDictionary: aPlanDictionary ].
	preCopyHooks := GtLPreCopyHook
			allFromSpecDictionaries: (aDictionary at: 'preCopyHooks' ifAbsent: [ #() ]).
	timeout := (aDictionary at: 'timeoutSeconds' ifAbsent: [ timeout asSeconds ])
			seconds
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> recordVersionOf: aWorkSession step: aStep [
	| aVersion |
	aVersion := GtLInstallationVersion of: aWorkSession installation directory.
	aWorkSession installation
		version: (aVersion versionWith: nil);
		commit: aVersion commit.
	aStep message: 'copy of ' , path , ': ' , aVersion summary
]

{ #category : 'validation' }
GtLCopyInstallationImageSource >> resolvedPathOf: aPathString [
	| aReference |
	aReference := (FileSystem disk referenceTo: aPathString) asAbsolute
			canonicalize.
	^ aReference fileSystem store gtlRealPathOf: aReference path
]

{ #category : 'validation' }
GtLCopyInstallationImageSource >> runningImageProblemIn: aSourceDirectory [
	(aSourceDirectory / 'workbench.lock') exists ifFalse: [ ^ nil ].
	^ 'an image may run from ' , aSourceDirectory fullName
		, ' (it has a workbench.lock): copy an installation that is not running'
]

{ #category : 'problems' }
GtLCopyInstallationImageSource >> runningImageProblemIn: aSourceDirectory of: aWorkbench [
	"Validation reads cached facts only: a work session whose image runs from the folder, the monitor's last look at the folder, or a lock left in it. Plan the copy asks the OS again."

	(aWorkbench workSessions
		detect: [ :each | 
			each installation notNil
				and: [ each installation directory = aSourceDirectory
						and: [ each facts notNil and: [ each facts imageAlive ] ] ] ]
		ifNone: [ nil ])
		ifNotNil: [ :aWorkSession | 
			^ 'the image of ' , aWorkSession name , ' runs from '
				, aSourceDirectory fullName , ': stop it, then copy' ].
	((aWorkbench monitor imagesRunningFrom: aSourceDirectory) ifNil: [ #() ])
		reject: [ :each | each value pid = aWorkbench environment platform currentProcessId ]
		thenDo: [ :aClaim | 
			^ 'an image runs from ' , aSourceDirectory fullName , ': '
				, aClaim value printString , ' (from ' , aClaim key
				, ', seen by the monitor): copy an installation that is not running' ].
	^ self runningImageProblemIn: aSourceDirectory
]

{ #category : 'code sync' }
GtLCopyInstallationImageSource >> sessionImageCodeIn: aWorkbench [
	"A copy of this manager image has its saved code: the manager's packages, as last saved."

	self copiesThisManagerImage ifFalse: [ ^ super sessionImageCodeIn: aWorkbench ].
	^ GtLSessionImageCode
		version: GtLStartupRun codeVersion
		origin: 'a copy of this manager image, as last saved'
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> sourceDirectoryFor: aWorkSession [
	^ aWorkSession workbench layout fileAt: path
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> subStrategies [
	^ (OrderedCollection with: plan)
		addAll: preCopyHooks;
		yourself
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> timeout: aDuration [
	timeout := aDuration
]

{ #category : 'converting' }
GtLCopyInstallationImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'path' put: path;
		at: 'plan' put: plan asSpecDictionary;
		at: 'preCopyHooks'
			put: (preCopyHooks collect: [ :each | each asSpecDictionary ]) asArray;
		at: 'timeoutSeconds' put: timeout asSeconds
]
