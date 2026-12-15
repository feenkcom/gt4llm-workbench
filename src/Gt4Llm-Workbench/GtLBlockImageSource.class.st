"
I provision with a block source [ :anImageDirectory :aStep | ... ]: a client's own mechanism, or fake installations in examples.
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

{ #category : 'steps' }
GtLBlockImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: self label
		do: [ :aStep | 
			(Smalltalk compiler evaluate: source)
				value: aWorkSession installation directory
				value: aStep ])
		intent: 'runs the source''s own block on the installation folder'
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
