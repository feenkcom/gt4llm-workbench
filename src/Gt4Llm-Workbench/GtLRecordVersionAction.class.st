"
I am the step that records in the installation the version of the image a copy or a local build made.

I perform through the image source ({{gtMethod:GtLCopyInstallationImageSource>>#recordVersionOf:step:}}, {{gtMethod:GtLLocalBuildImageSource>>#recordVersionOf:step:}}), which reads the files with {{gtClass:GtLInstallationVersion}}. A release needs no such step: its tag is its version. My persisted type is session.recordVersion.
"
Class {
	#name : 'GtLRecordVersionAction',
	#superclass : 'GtLImageSourceAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRecordVersionAction class >> jsonType [
	^ 'session.recordVersion'
]

{ #category : 'accessing' }
GtLRecordVersionAction >> intent [
	^ 'records the version of the image in the installation'
]

{ #category : 'running' }
GtLRecordVersionAction >> performIn: aContext [
	^ self imageSource
		recordVersionOf: (self workSessionIn: aContext)
		step: aContext
]
