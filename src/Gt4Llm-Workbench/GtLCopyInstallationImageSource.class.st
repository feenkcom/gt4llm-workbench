"
I am an image source that makes the installation of a work session as a copy of an existing installation that no image runs.

Only the saved files are copied, never the unsaved state of a running image: validation refuses a source from which an image runs as far as the workbench knows ({{gtMethod:GtLCopyInstallationImageSource>>#runningImageProblemIn:of:}}), and the step that plans the copy asks the operating system again. A copy of the workbench image's own folder is allowed: it has the workbench image's code as last saved, and a new request for it proposes Take the workbench image's code ({{gtMethod:GtLCopyInstallationImageSource>>#defaultCodePolicyIn:}}), which gives it the workbench image's code at every start, its unsaved changes too.

My plan fragment ({{gtMethod:GtLCopyInstallationImageSource>>#addProvisioningActionsTo:from:planner:}}):
- first the actions of my pre-copy hooks ({{gtClass:GtLPreCopyHook}}) and of the spec's lifecycle hooks at #beforeCopy ({{gtMethod:GtLWorkSessionPlanner>>#beforeCopyActionsOf:from:}});
- the plan of the copy ({{gtClass:GtLPlanCopyAction}}), which my copy plan ({{gtClass:GtLCopyPlan}}) decides entry by entry: copied, linked to the source or linked file by file;
- the copy of the copied entries, a clone where the volume can ({{gtClass:GtLCopyEntriesAction}}), and the links ({{gtClass:GtLLinkSharedEntriesAction}}), both reading the entries the plan step gave;
- the version of the copied files ({{gtMethod:GtLCopyInstallationImageSource>>#recordVersionOf:step:}}).

What Refresh and Update keep is my copy plan's ({{gtMethod:GtLCopyPlan>>#keptOnRefresh}}); a copy for them leaves those parts out, as the swap moves them in from the image it replaces. Whether my installation links into a folder is judged by the links the copy made ({{gtMethod:GtLCopyInstallationImageSource>>#linksInto:for:}}), so a Refresh or a Delete that would break those links is refused. My persisted type is copyInstallation.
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

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	"First what the hooks do before the copy (GtLWorkSessionPlanner>>#beforeCopyActionsOf:from:: my own pre-copy hooks', then the spec's lifecycle hooks'), then the copy: its plan, whose entries the copy and the links read as an output of the same plan."

	| aPlanStep |
	(aPlanner beforeCopyActionsOf: self from: aFacts)
		do: [ :each |
			aPlanner
				add: each
				to: aPlan
				from: aFacts ].
	aPlanStep := aPlanner
			add: (GtLPlanCopyAction label: 'Plan the copy' imageSource: self)
			to: aPlan
			from: aFacts.
	aPlanner
		add: (GtLCopyEntriesAction
				label: 'Copy files (APFS clone where possible)'
				imageSource: self
				entries: (GtLOutputReference step: aPlanStep index key: 'entries'))
		to: aPlan
		from: aFacts.
	aPlanner
		add: (GtLLinkSharedEntriesAction
				label: 'Link shared entries'
				imageSource: self
				entries: (GtLOutputReference step: aPlanStep index key: 'entries'))
		to: aPlan
		from: aFacts.
	(aPlanner
		add: (GtLRecordVersionAction label: 'Record version' imageSource: self)
		to: aPlan
		from: aFacts) intent: 'records the version of the copied image'
]

{ #category : 'code policy' }
GtLCopyInstallationImageSource >> agentImageCodeIn: aWorkbench [
	"A copy of this workbench image has its saved code: the workbench image's packages, as last saved."

	self copiesThisWorkbenchImage ifFalse: [ ^ super agentImageCodeIn: aWorkbench ].
	^ GtLAgentImageCode
		version: GtLAgentImageStartup codeVersion
		origin: 'a copy of this workbench image, as last saved'
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> buildKind [
	^ 'copy'
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> copiesThisWorkbenchImage [
	^ path notNil and: [ self isWorkbenchImageFolder: path ]
]

{ #category : 'code policy' }
GtLCopyInstallationImageSource >> defaultCodePolicyIn: aWorkbench [
	"A copy of this workbench image gets the workbench image's code at every start, its unsaved changes too."

	^ self copiesThisWorkbenchImage
		ifTrue: [ GtLWorkbenchImageCodePolicy new ]
		ifFalse: [ super defaultCodePolicyIn: aWorkbench ]
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> entriesOf: theRecords for: aWorkSession [
	"The entries the copy plan's step gave as its output, read back against the installation to copy."

	| aSource |
	aSource := self sourceDirectoryFor: aWorkSession.
	^ theRecords
		collect: [ :each | 
			GtLCopyPlanEntry
				source: (aSource resolveString: (each at: 'relativePath'))
				relativePath: (each at: 'relativePath')
				kind: (each at: 'kind') asSymbol ]
]

{ #category : 'form' }
GtLCopyInstallationImageSource >> formCaption [
	^ self copiesThisWorkbenchImage
		ifTrue: [ 'Copy of this workbench image: its last saved files are copied, not what is unsaved; the default workbench of the copy starts inactive' ]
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
		with: aWorkSession system host processes
		exceptPid: aWorkSession system host processes currentProcessId
]

{ #category : 'provisioning' }
GtLCopyInstallationImageSource >> freshRunningImageProblemIn: aSourceDirectory with: aProcessService exceptPid: aPid [
	"The same query as a start: a live lock, or a VM whose arguments name the source's .image. This image (aPid) is no claim on its own folder: its copy is a copy of its saved files."

	^ (((GtLImageInstallation new directory: aSourceDirectory)
		liveClaimsWith: aProcessService) reject: [ :each | each value pid = aPid ])
		ifEmpty: [ nil ]
		ifNotEmpty: [ :theClaims | 
			'an image runs from ' , aSourceDirectory fullName , ': '
				, theClaims first value printString , ' (from ' , theClaims first key
				, '): copy an installation that is not running' ]
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> hasLinksIn: anInstallationDirectory [
	"Whether the copy in anInstallationDirectory has a link where my plan links: a linked entry that is a link, or an entry linked file by file whose tree holds one."

	anInstallationDirectory exists ifFalse: [ ^ false ].
	^ (plan entriesFrom: anInstallationDirectory)
		anySatisfy: [ :each | 
			(each isLinked and: [ each source isSymlink ])
				or: [ each isLinkedPerFile and: [ self treeHasALink: each source ] ] ]
]

{ #category : 'initialization' }
GtLCopyInstallationImageSource >> initialize [
	super initialize.
	plan := GtLCopyPlan plainGt.
	preCopyHooks := OrderedCollection new.
	timeout := 30 minutes
]

{ #category : 'validation' }
GtLCopyInstallationImageSource >> isWorkbenchImageFolder: aPathString [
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
GtLCopyInstallationImageSource >> link: theEntries for: aWorkSession step: aContext [
	| aLinkMaker aTarget theLinked thePerFile aFileCount |
	aLinkMaker := GtLLinkMaker new.
	aTarget := (aWorkSession installationIn: aContext) directory.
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
	aContext
		progress: theLinked size + thePerFile size
		of: theLinked size + thePerFile size
		unit: #entries.
	aContext
		message: theLinked size printString , ' linked, ' , aFileCount printString
				, ' files linked one by one'
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> linksInto: aDirectory for: aWorkSession [
	"Judged by the links the copy made, not by the plan's patterns: a pattern that names nothing in the source, such as the package cache of a GT release, makes no link. While an operation of the copy runs, the patterns stand for the links it may still make; a copy that failed or was cancelled before it linked holds none."

	| aSource anInstallation |
	plan hasLinks ifFalse: [ ^ false ].
	aSource := self sourceDirectoryFor: aWorkSession.
	(aSource = aDirectory or: [ aDirectory containsPath: aSource path ])
		ifFalse: [ ^ false ].
	aWorkSession isBusy ifTrue: [ ^ true ].
	anInstallation := aWorkSession installation.
	anInstallation ifNil: [ ^ false ].
	^ self hasLinksIn: anInstallation directory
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
GtLCopyInstallationImageSource >> planCopyFor: aWorkSession step: aContext [
	"Fresh precondition: the source has no running image now, and the target starts empty (a retry or refresh replaces a partial copy). In a Refresh or Update the parts it keeps from the image it replaces are not copied."

	| aSource theKept theEntries |
	aSource := self sourceDirectoryFor: aWorkSession.
	(self freshRunningImageProblemIn: aSource for: aWorkSession)
		ifNotNil: [ :aProblem | self error: aProblem ].
	aContext host deleteTree: (aWorkSession installationIn: aContext) directory.
	theKept := self pathsKeptFromTheImageReplacedBy: aContext of: aWorkSession.
	theEntries := plan entriesFrom: aSource leavingOut: theKept.
	aContext
		message: (theEntries select: [ :each | each isCopied ]) size printString , ' copied, '
				, (theEntries select: [ :each | each isLinked ]) size printString
				, ' linked, '
				, (theEntries select: [ :each | each isLinkedPerFile ]) size printString
				, ' linked per file'
				, (theKept
						ifEmpty: [ '' ]
						ifNotEmpty: [ ', ' , theKept size printString , ' kept from the image it replaces' ]).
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
GtLCopyInstallationImageSource >> recordVersionOf: aWorkSession step: aContext [
	"In a Refresh or Update the copy left out the parts it keeps from the image it replaces (pathsKeptFromTheImageReplacedBy:of:): the version reads them in that image, where they are until the swap moves them in."

	| anInstallation theKept aVersion |
	anInstallation := aWorkSession installationIn: aContext.
	theKept := self pathsKeptFromTheImageReplacedBy: aContext of: aWorkSession.
	aVersion := GtLInstallationVersion of: anInstallation directory.
	theKept
		ifNotEmpty: [ aVersion readKept: theKept from: aWorkSession installation directory ].
	anInstallation
		version: (aVersion versionWith: nil);
		commit: aVersion commit.
	aContext message: 'copy of ' , path , ': ' , aVersion summary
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
						and: [ each latestProbe notNil and: [ each latestProbe imageAlive ] ] ] ]
		ifNone: [ nil ])
		ifNotNil: [ :aWorkSession | 
			^ 'the image of ' , aWorkSession name , ' runs from '
				, aSourceDirectory fullName , ': stop it, then copy' ].
	((aWorkbench monitor imagesRunningFrom: aSourceDirectory) ifNil: [ #() ])
		reject: [ :each | each value pid = aWorkbench system host processes currentProcessId ]
		thenDo: [ :aClaim | 
			^ 'an image runs from ' , aSourceDirectory fullName , ': '
				, aClaim value printString , ' (from ' , aClaim key
				, ', seen by the monitor): copy an installation that is not running' ].
	^ self runningImageProblemIn: aSourceDirectory
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> sourceDirectoryFor: aWorkSession [
	^ aWorkSession workbench layout fileAt: path
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> subRecords [
	^ (OrderedCollection with: plan)
		addAll: preCopyHooks;
		yourself
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> timeout [
	^ timeout
]

{ #category : 'accessing' }
GtLCopyInstallationImageSource >> timeout: aDuration [
	timeout := aDuration
]

{ #category : 'testing' }
GtLCopyInstallationImageSource >> treeHasALink: aReference [
	aReference isSymlink ifTrue: [ ^ true ].
	aReference isDirectory ifFalse: [ ^ false ].
	^ aReference children anySatisfy: [ :each | self treeHasALink: each ]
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
