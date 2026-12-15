"
I provide the installation of a new work session: I validate myself, resolve my parameters into the spec (a tag, a path), contribute the provisioning steps of Create and Retry, tell the version and whether the work session owns the installation.
"
Class {
	#name : 'GtLImageSource',
	#superclass : 'GtLWorkbenchStrategy',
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
GtLImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	self subclassResponsibility
]

{ #category : 'accessing' }
GtLImageSource >> buildKind [
	^ self subclassResponsibility
]

{ #category : 'code sync' }
GtLImageSource >> defaultAgentConfigurationSourceIn: aWorkbench [
	^ GtLManagerAgentConfigurationSource new
]

{ #category : 'code sync' }
GtLImageSource >> defaultCodeSyncIn: aWorkbench [
	"The manager does not know the image's workbench code: it pushes its own only where the image's is older or missing, never a downgrade."

	^ GtLPushWhenOlderCodeSync new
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

{ #category : 'accessing' }
GtLImageSource >> ownsInstallation [
	^ true
]

{ #category : 'code sync' }
GtLImageSource >> sessionImageCodeIn: aWorkbench [
	"What the manager knows of the workbench code of the image I provide, before it starts."

	^ GtLSessionImageCode
		unknown: 'the image source does not say before the first start'
]

{ #category : 'accessing' }
GtLImageSource >> version [
	^ nil
]
