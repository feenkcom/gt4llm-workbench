"
I am the step of a release image source that unpacks the downloaded release into the installation folder.

I am the unpack of Gt4Llm-Operations-Images ({{gtClass:GtLUnpackAction}}: the folder marker, its check and the unpack as a long command), with my archive, folder and exit file found from the image source: the release's zip in the release cache, the installation my step provisions and logs/unpack.exit of the session folder. I need the host intent of my superclass, #unpackArchive.

I have no undo of my own ({{gtMethod:GtLUnpackReleaseAction>>#compensationIn:}}). In a Refresh image or Update image my folder is `image.new`, which the undo of the provisioning removes ({{gtClass:GtLRemoveImageNewAction}}); in a Create the folder step is a commit point before me, so a Create cut here leaves an incomplete work session that Retry or Delete repairs. My persisted type is release.unpack.
"
Class {
	#name : 'GtLUnpackReleaseAction',
	#superclass : 'GtLUnpackAction',
	#traits : 'TGtLImageSourceStep',
	#classTraits : 'TGtLImageSourceStep classTrait',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLUnpackReleaseAction class >> jsonType [
	^ 'release.unpack'
]

{ #category : 'running' }
GtLUnpackReleaseAction >> archiveIn: aStep [
	^ (self imageSource) cachedZipIn: (self workSessionIn: aStep) workbench
]

{ #category : 'running' }
GtLUnpackReleaseAction >> compensationIn: aStep [
	^ nil
]

{ #category : 'running' }
GtLUnpackReleaseAction >> exitFileIn: aStep [
	^ (self workSessionIn: aStep) directory / 'logs' / 'unpack.exit'
]

{ #category : 'running' }
GtLUnpackReleaseAction >> folderIn: aStep [
	^ ((self workSessionIn: aStep) installationIn: aStep) directory
]

{ #category : 'accessing' }
GtLUnpackReleaseAction >> folderLocation [
	"I have no folder parameter: my folder is the installation my step provisions (folderIn:)."

	^ self shouldNotImplement
]

{ #category : 'accessing' }
GtLUnpackReleaseAction >> intent [
	^ 'unpacks the release into the installation folder, under a marker of its own'
]
