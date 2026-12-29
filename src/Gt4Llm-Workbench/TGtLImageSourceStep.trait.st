"
I am what every step of an image source's plan fragment has: a label and the record of the image source it performs through.

My class side makes the action with both parameters ({{gtMethod:TGtLImageSourceStep class>>#label:imageSource:}}); {{gtMethod:TGtLImageSourceStep>>#imageSource}} reads the record back to the image source, and fails with the record's problem when no class reads it. {{gtClass:GtLImageSourceAction}} uses me, and so do the steps that are generic actions of Gt4Llm-Operations-Images, {{gtClass:GtLUnpackReleaseAction}} and {{gtClass:GtLCopyEntriesAction}}.
"
Trait {
	#name : 'TGtLImageSourceStep',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
TGtLImageSourceStep classSide >> label: aLabel imageSource: anImageSource [
	^ self
		with: (Dictionary new
				at: 'label' put: aLabel;
				at: 'imageSource' put: anImageSource asSpecDictionary;
				yourself)
]

{ #category : 'declaring' }
TGtLImageSourceStep classSide >> parameters [
	^ {GtLActionParameter named: #label kind: #string.
		GtLActionParameter named: #imageSource kind: #json}
]

{ #category : 'accessing' }
TGtLImageSourceStep >> imageSource [
	"The image source my record holds (imageSource), read back."

	| aSource |
	aSource := GtLRecordTypes new
			recordFrom: (self at: #imageSource)
			role: #imageSource.
	aSource isResolved ifFalse: [ self error: aSource problem ].
	^ aSource
]

{ #category : 'accessing' }
TGtLImageSourceStep >> label [
	^ self at: #label
]
