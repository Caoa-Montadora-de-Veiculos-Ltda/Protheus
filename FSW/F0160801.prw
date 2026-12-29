#Include "TOTVS.CH"
#INCLUDE "FWMVCDEF.CH"

/*/{Protheus.doc} F0160801
    
    Bloqueia campos especificos da SN1 para edição
                        
@author     Gilvan Reis
@since      23/02/2026
@param      MV_XEDTSN1
/*/
User Function F0160801(oObj)

    Local cCodUsr := RetCodUsr()
    Local cUsers  := SuperGetMV("MV_XEDTSN1", .F.,"")//Usuarios liberados para alterar campos fiscais da SN1

    IF !(cCodUsr $ cUsers)

        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_CALCPIS", MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_ORIGCRD", MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_CSTPIS" , MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_ALIQPIS", MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_CSTCOFI", MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_ALIQCOF", MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_CODBCC" , MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))
        oObj:GetModel("SN1MASTER"):GetStruct():SetProperty("N1_CBCPIS" , MODEL_FIELD_WHEN, FwBuildFeature(STRUCT_FEATURE_WHEN , ".F."))

    Endif 

Return NIL
