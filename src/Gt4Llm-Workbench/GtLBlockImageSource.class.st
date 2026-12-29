"
I am an image source given as the Smalltalk source of a block that provides the installation: a client's own mechanism, or fake installations in examples.

The block takes the image folder and the step's context: `[ :anImageDirectory :aContext | ... ]`.

My plan fragment is one step ({{gtClass:GtLBlockImageSourceAction}}) that compiles the block when it runs and values it with the installation folder and the step. My record keeps the label, the version and the block's source, so a spec and a plan that hold me stay data. My persisted type is block; the request form does not edit me: a profile names me, and the form keeps me as the profile's image.
"
Class {
	#name : 'GtLBlockImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'label',
		'source',
		'version'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLBlockImageSource class >> jsonType [
	^ 'block'
]

{ #category : 'instance creation' }
GtLBlockImageSource class >> label: aLabel version: aVersion source: aBlockSource [
	^ self new
		setLabel: aLabel
		version: aVersion
		source: aBlockSource
]

{ #category : 'provisioning' }
GtLBlockImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	aPlanner
		add: (GtLBlockImageSourceAction label: self label source: source)
		to: aPlan
		from: aFacts
]

{ #category : 'accessing' }
GtLBlockImageSource >> buildKind [
	^ 'block'
]

{ #category : 'accessing' }
GtLBlockImageSource >> label [
	^ label ifNil: [ 'Block image source' ]
]

{ #category : 'converting' }
GtLBlockImageSource >> readSpecParameters: aDictionary [
	label := aDictionary at: 'label' ifAbsent: [ nil ].
	version := aDictionary at: 'version' ifAbsent: [ nil ].
	source := aDictionary at: 'source' ifAbsent: [ '[ :aDirectory :aStep | ]' ]
]

{ #category : 'initialization' }
GtLBlockImageSource >> setLabel: aLabel version: aVersion source: aBlockSource [
	label := aLabel.
	version := aVersion.
	source := aBlockSource
]

{ #category : 'accessing' }
GtLBlockImageSource >> version [
	^ version
]

{ #category : 'converting' }
GtLBlockImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'label' put: label;
		at: 'version' put: version;
		at: 'source' put: source
]
