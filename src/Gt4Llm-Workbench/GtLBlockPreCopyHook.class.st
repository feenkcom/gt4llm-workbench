"
I am a pre-copy hook given as the source of a block [ :aSourceDirectory :aStep | ... ], for examples and quick client experiments.
"
Class {
	#name : 'GtLBlockPreCopyHook',
	#superclass : 'GtLPreCopyHook',
	#instVars : [
		'label',
		'source'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLBlockPreCopyHook class >> jsonType [
	^ 'block'
]

{ #category : 'instance creation' }
GtLBlockPreCopyHook class >> label: aLabel source: aBlockSource [
	^ self new setLabel: aLabel source: aBlockSource
]

{ #category : 'provisioning' }
GtLBlockPreCopyHook >> addStepsTo: anOperation for: aWorkSession copying: aCopySource [
	anOperation
		addStep: self label
		do: [ :aStep | 
			(Smalltalk compiler evaluate: source)
				value: (aCopySource sourceDirectoryFor: aWorkSession)
				value: aStep ]
]

{ #category : 'accessing' }
GtLBlockPreCopyHook >> label [
	^ label ifNil: [ 'pre-copy hook (no label)' ]
]

{ #category : 'validation' }
GtLBlockPreCopyHook >> problemsFor: aRequest [
	source ifNil: [ ^ {'the pre-copy hook has no block source'} ].
	^ #()
]

{ #category : 'spec' }
GtLBlockPreCopyHook >> readSpecParameters: aDictionary [
	label := aDictionary at: 'label' ifAbsent: [ nil ].
	source := aDictionary at: 'source' ifAbsent: [ nil ]
]

{ #category : 'initialization' }
GtLBlockPreCopyHook >> setLabel: aLabel source: aBlockSource [
	label := aLabel.
	source := aBlockSource
]

{ #category : 'spec' }
GtLBlockPreCopyHook >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'label' put: label;
		at: 'source' put: source
]
