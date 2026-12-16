"
I register an existing installation in place (for example the user's ~/gt/images/gt-dev0NN): nothing is copied and the installation is never deleted with the work session.
"
Class {
	#name : 'GtLExistingInstallationImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'path'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'form' }
GtLExistingInstallationImageSource class >> formLabel [
	<gtLWorkbenchFormChoice: 4>
	^ 'Existing installation'
]

{ #category : 'persistence' }
GtLExistingInstallationImageSource class >> jsonType [
	^ 'inPlace'
]

{ #category : 'instance creation' }
GtLExistingInstallationImageSource class >> path: aPathString [
	^ self new path: aPathString
]

{ #category : 'form' }
GtLExistingInstallationImageSource class >> useFormText: aString in: aRequest [
	aRequest useExistingInstallation: aString
]

{ #category : 'steps' }
GtLExistingInstallationImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Register installation in place'
		do: [ :aStep | aStep message: path , ' (never deleted with the work session)' ])
		intent: 'uses the installation where it is; it is never deleted with the work session'
]

{ #category : 'accessing' }
GtLExistingInstallationImageSource >> buildKind [
	^ 'in place'
]

{ #category : 'form' }
GtLExistingInstallationImageSource >> formCaption [
	^ 'Installation folder (with a .image file)'
]

{ #category : 'form' }
GtLExistingInstallationImageSource >> formChoice [
	^ #existingInstallation
]

{ #category : 'form' }
GtLExistingInstallationImageSource >> formText [
	^ path ifNil: [ '' ]
]

{ #category : 'provisioning' }
GtLExistingInstallationImageSource >> installationFor: aWorkSession [
	^ (super installationFor: aWorkSession)
		directory: (aWorkSession workbench layout fileAt: path);
		yourself
]

{ #category : 'accessing' }
GtLExistingInstallationImageSource >> label [
	^ path
		ifNil: [ 'existing installation (not chosen)' ]
		ifNotNil: [ 'existing installation ' , path ]
]

{ #category : 'accessing' }
GtLExistingInstallationImageSource >> ownsInstallation [
	^ false
]

{ #category : 'accessing' }
GtLExistingInstallationImageSource >> path: aPathString [
	path := aPathString
]

{ #category : 'validating' }
GtLExistingInstallationImageSource >> problemsFor: aRequest [
	"Validation never raises: a folder that does not exist is a problem like a folder without an image."

	| aFolder |
	path
		ifNil: [ ^ {'choose the existing installation: a folder with a .image file'} ].
	aFolder := aRequest workbench layout fileAt: path.
	aFolder isDirectory ifFalse: [ ^ {'no folder ' , path} ].
	(aFolder filesMatching: '*.image') ifEmpty: [ ^ {'no .image file in ' , path} ].
	^ #()
]

{ #category : 'converting' }
GtLExistingInstallationImageSource >> readSpecParameters: aDictionary [
	path := aDictionary at: 'path' ifAbsent: [ nil ]
]

{ #category : 'converting' }
GtLExistingInstallationImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'path' put: path
]
