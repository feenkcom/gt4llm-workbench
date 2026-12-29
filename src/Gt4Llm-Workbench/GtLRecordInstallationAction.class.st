"
I am the step after an image source's last step that checks the installation is complete and records it as provisioned in the descriptor.

An installation without its image file or its VM fails me, before any process starts ({{gtMethod:GtLWorkSession>>#recordProvisioned:}}); the work session then stays Incomplete for Retry. {{gtClass:GtLStartImagePlanner}} adds me for Create and Retry, after {{gtClass:GtLBeginProvisioningAction}} and the image source's steps.
"
Class {
	#name : 'GtLRecordInstallationAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLRecordInstallationAction class >> jsonType [
	^ 'session.recordInstallation'
]

{ #category : 'accessing' }
GtLRecordInstallationAction >> intent [
	^ 'checks that the installation is complete (an image file and the VM) and records it; an incomplete one stops Create before any process starts'
]

{ #category : 'accessing' }
GtLRecordInstallationAction >> label [
	^ 'Record the installation'
]

{ #category : 'running' }
GtLRecordInstallationAction >> performIn: aContext [
	^ (self workSessionIn: aContext) recordProvisioned: aContext
]
