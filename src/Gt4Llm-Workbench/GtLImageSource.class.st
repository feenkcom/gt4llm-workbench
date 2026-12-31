"
I am where the installation of a work session comes from: the GT image, VM and files its agent image runs.

A work session's spec names one of my subclasses, a typed record of the role imageSource, so the descriptor and the journal keep the source as data, never as a class name. I install nothing myself: I add the typed actions that provide my installation to a plan ({{gtMethod:GtLImageSource>>#addProvisioningActionsTo:from:planner:}}). Create and Retry place them between the work session's own steps that begin and record the provisioning ({{gtMethod:GtLStartImagePlanner>>#addInstallationStepsTo:from:}}); Refresh image and Update image provision into `image.new` ({{gtClass:GtLRefreshImagePlanner}}). Those steps are image source actions ({{gtClass:GtLImageSourceAction}}).

What a caller also asks me:
- the problems of a request, and the same again on fresh state before a Refresh removes anything ({{gtMethod:GtLTypedRecord>>#problemsFor:}}, {{gtMethod:GtLImageSource>>#freshProblemsFor:}});
- whether the work session owns my installation ({{gtMethod:GtLImageSource>>#ownsInstallation}}): Refresh and Delete never touch one it only uses;
- what a Refresh or Update keeps of the old image, by default its git repositories and Epicea sessions ({{gtMethod:GtLImageSource>>#keptOnRefresh}});
- what is known of the image's workbench code before it starts ({{gtMethod:GtLImageSource>>#agentImageCodeIn:}}), and the code policy a new request proposes ({{gtMethod:GtLImageSource>>#defaultCodePolicyIn:}}): Take it if newer ({{gtClass:GtLNewerCodePolicy}}), except for a copy of this workbench image. A spec that names no policy takes the workbench image's code ({{gtMethod:GtLAgentImageSpec>>#codePolicy}}).

The request form edits {{gtClass:GtLLocalBuildImageSource}}, {{gtClass:GtLReleaseImageSource}}, {{gtClass:GtLCopyInstallationImageSource}} and {{gtClass:GtLExistingInstallationImageSource}}; it keeps any other source a profile names, such as a {{gtClass:GtLBlockImageSource}}, as it is ({{gtMethod:GtLImageSource>>#formChoice}}).
"
Class {
	#name : 'GtLImageSource',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'form' }
GtLImageSource class >> formChoiceClassAt: aChoice [
	^ GtLFormChoices classUnder: self at: aChoice
]

{ #category : 'form' }
GtLImageSource class >> formChoices [
	^ GtLFormChoices choicesUnder: self
]

{ #category : 'form' }
GtLImageSource class >> formDefaultText [
	^ ''
]

{ #category : 'form' }
GtLImageSource class >> formLabel [
	<gtLWorkbenchFormChoice: 5>
	^ 'The profile''s image'
]

{ #category : 'testing' }
GtLImageSource class >> isAbstract [
	^ self == GtLImageSource
]

{ #category : 'persistence' }
GtLImageSource class >> jsonRole [
	^ #imageSource
]

{ #category : 'refresh' }
GtLImageSource class >> plainGtKeptOnRefresh [
	"The parts of a plain GT image folder that hold the work session's own work: its git repositories and its Epicea sessions."

	^ #('pharo-local/iceberg' 'pharo-local/ombu-sessions')
]

{ #category : 'form' }
GtLImageSource class >> useFormText: aString in: aRequest [
	aRequest useProfileImageSource
]

{ #category : 'provisioning' }
GtLImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	"My plan fragment: the actions that provide my installation, which aPlanner adds to aPlan (GtLWorkSessionPlanner>>#add:to:from:). It sits between the work session's own steps that begin the provisioning and record the installation (GtLStartImagePlanner>>#addInstallationStepsTo:from:); in a Refresh it provides the new image in image.new (GtLRefreshImagePlanner)."

	self subclassResponsibility
]

{ #category : 'code policy' }
GtLImageSource >> agentImageCodeIn: aWorkbench [
	"What the workbench image knows of the workbench code of the image I provide, before it starts."

	^ GtLAgentImageCode
		unknown: 'the image source does not say before the first start'
]

{ #category : 'accessing' }
GtLImageSource >> buildKind [
	^ self subclassResponsibility
]

{ #category : 'code policy' }
GtLImageSource >> defaultCodePolicyIn: aWorkbench [
	"The workbench image does not know the image's workbench code: the image takes its code only where the image's is older or missing, never a downgrade."

	^ GtLNewerCodePolicy new
]

{ #category : 'form' }
GtLImageSource >> formCaption [
	"The caption of the form's image field; the profile's own source has no field."

	^ ''
]

{ #category : 'form' }
GtLImageSource >> formChoice [
	"Which choice of the request form I am: the form edits #localBuild, #release, #copyOfInstallation and #existingInstallation, and keeps any other source of the profile as it is."

	^ #profile
]

{ #category : 'form' }
GtLImageSource >> formText [
	^ ''
]

{ #category : 'refresh' }
GtLImageSource >> freshProblemsFor: aWorkSession [
	"The problems of a request, asked again for a work session on fresh state before Refresh removes anything: problemsFor: reads only the workbench of its argument."

	^ self problemsFor: aWorkSession
]

{ #category : 'views' }
GtLImageSource >> gtSourceFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Image source';
		priority: 5;
		question: 'Where does the installation of the work session come from, which version, and does the work session own it?';
		items: [ {'Choice' -> self formChoice.
				'As the form shows it' -> self formText.
				'Made by' -> self buildKind.
				'Version' -> self version.
				'Owns its installation' -> self ownsInstallation.
				'Quick to provision' -> self isQuickToProvision.
				'Pre-copy hooks' -> self preCopyHooks} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 180;
		column: 'Value' text: [ :each | GtLViewText of: each value ];
		send: [ :each | each value ]
]

{ #category : 'provisioning' }
GtLImageSource >> installationFor: aWorkSession [
	^ GtLImageInstallation new
		directory: aWorkSession directory / 'image';
		buildKind: self buildKind;
		origin: self label;
		version: self version;
		owned: self ownsInstallation;
		yourself
]

{ #category : 'testing' }
GtLImageSource >> isQuickToProvision [
	^ true
]

{ #category : 'refresh' }
GtLImageSource >> keptOnRefresh [
	"Relative paths that Refresh and Update move from the old image folder into the new one."

	^ self class plainGtKeptOnRefresh
]

{ #category : 'testing' }
GtLImageSource >> linksInto: aDirectory for: aWorkSession [
	"Whether the installation I provide for aWorkSession has links into aDirectory: deleting or replacing aDirectory would break it."

	^ false
]

{ #category : 'validating' }
GtLImageSource >> notesFor: aRequest [
	"What a request tells of me without refusing Create."

	^ #()
]

{ #category : 'accessing' }
GtLImageSource >> ownsInstallation [
	^ true
]

{ #category : 'refresh' }
GtLImageSource >> pathsKeptFromTheImageReplacedBy: aContext of: aWorkSession [
	"The parts kept on refresh (keptOnRefresh) that the swap of a Refresh or Update moves from the image it replaces into image.new (GtLImageRefresh>>#keptPaths): they are not in image.new before the swap, so its version reads them where they are (GtLInstallationVersion>>#readKept:from:), and a copy leaves them out. None for a Create."

	| anOld |
	anOld := aWorkSession installation.
	(anOld isNil or: [ (aWorkSession installationIn: aContext) == anOld ])
		ifTrue: [ ^ #() ].
	^ (self keptOnRefresh
		select: [ :each | aWorkSession spec imageSource keptOnRefresh includes: each ])
		select: [ :each | 
			| aPart |
			aPart := anOld directory resolveString: each.
			aPart exists or: [ aPart isSymlink ] ]
]

{ #category : 'accessing' }
GtLImageSource >> preCopyHooks [
	"The hooks whose actions run before an installation is copied: only a copy of an installation has them (GtLCopyInstallationImageSource)."

	^ #()
]

{ #category : 'resolving' }
GtLImageSource >> resolveIn: aWorkbench [
	"What a spec of a new work session needs to know of me that depends on the workbench at Create; nothing, but for a release that follows a rule (GtLReleaseImageSource)."

	
]

{ #category : 'accessing' }
GtLImageSource >> version [
	^ nil
]
