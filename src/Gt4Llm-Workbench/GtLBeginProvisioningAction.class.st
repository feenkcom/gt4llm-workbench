"
I am the step that notes in the descriptor that the provisioning of a work session's installation began, before the image source's first step.

If provisioning stops before the installation is recorded ({{gtClass:GtLRecordInstallationAction}}), the work session is Incomplete and Retry provisions it again. {{gtClass:GtLStartImagePlanner}} adds me, with the image source's steps after me, for Create and Retry ({{gtMethod:GtLStartImagePlanner>>#addInstallationStepsTo:from:}}).
"
Class {
	#name : 'GtLBeginProvisioningAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'declaring' }
GtLBeginProvisioningAction class >> jsonType [
	^ 'session.beginProvisioning'
]

{ #category : 'accessing' }
GtLBeginProvisioningAction >> intent [
	^ 'notes that provisioning began: if it stops here, the work session is incomplete and can be retried'
]

{ #category : 'accessing' }
GtLBeginProvisioningAction >> label [
	^ 'Begin provisioning'
]

{ #category : 'running' }
GtLBeginProvisioningAction >> performIn: aContext [
	^ (self workSessionIn: aContext) beginProvisioning: aContext
]
