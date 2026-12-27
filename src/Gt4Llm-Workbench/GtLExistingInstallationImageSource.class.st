"
I am an image source that uses an existing installation where it is, such as an image folder the user keeps.

Nothing is copied: my plan fragment is one step that registers the installation in place ({{gtClass:GtLRegisterInPlaceAction}}). The work session does not own the installation ({{gtMethod:GtLExistingInstallationImageSource>>#ownsInstallation}}), so it is never deleted with the work session and Refresh image refuses to replace it. A request is valid once my path names a folder with a .image file ({{gtMethod:GtLExistingInstallationImageSource>>#problemsFor:}}). My persisted type is inPlace.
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

{ #category : 'provisioning' }
GtLExistingInstallationImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	aPlanner
		add: (GtLRegisterInPlaceAction
				label: 'Register installation in place'
				imageSource: self)
		to: aPlan
		from: aFacts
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
GtLExistingInstallationImageSource >> path [
	^ path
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
