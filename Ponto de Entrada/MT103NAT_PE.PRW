#include "totvs.ch"

/*/{Protheus.doc} MT103NAT
Validar a digitação da natureza na NF de Entrada
@type  Function
@author Wanderley Silva	
@since 13/03/2025
@see https://tdn.totvs.com/display/public/PROT/MT103NAT
/*/

User Function MT103NAT()

    Local cCodNat  := PARAMIXB
    Local cNatZE1  := ""
    Local cNatSA2  := ""
    Local lRet     := .F.         
    Local aAreaSED := SED->(GetArea())
    Local cCodUsr   := RetCodUsr()
    Local cUsrExcpt := SuperGetMv("MV_NVLNAT", .F.,"") //Usuarios que não passam pela validação da amarração Natureza x Fornecedor

    Private _cFornece := cA100For
    Private _cLojaFor := cLoja

    If cTipo $ 'D'
        FWRestArea(aAreaSED)
        lRet := .T.
        Return lRet
    EndIf

	SED->(dbSetOrder(1))
	If SED->(dbSeek(xFilial("SED") + cCodNat ))
        lRet := .T.
	Else
        FWAlertWarning("Natureza não Cadastrada", "MT103NAT")
        lRet := .F.
    Endif

    cNatSA2 := Posicione("SA2",1,xFilial("SA2") + _cFornece + _cLojaFor,"A2_NATUREZ" )

    // Coso a chamada seja feita pelo Inbound não deve seguir com a validação
    If IsInCallStack("U_XCADP19") .or. IsInCallStack("U_XCADP20")
        Return .T.
    Endif

    ZE1->(dbSetOrder(1))
    If ZE1->(dbSeek(xFilial("ZE1") + _cFornece + _cLojaFor ))
        cNatZE1 := ZE1->ZE1_NATURE
    Endif

    IF lRet // Encontrou natureza SED mas nao na ZE1 e nem na SA2
        IF !(cCodUsr $ cUsrExcpt)
            IF !(Alltrim(cCodNat) $ (cNatSA2+"|"+cNatZE1))
                FWAlertWarning("Natureza "+cCodNat+" não permitida para este Fornecedor "+_cFornece+".", "MT103NAT")
                lRet := .F.
            EndIf
        EndIf
    EndIf

RestArea(aAreaSED)

Return lRet
