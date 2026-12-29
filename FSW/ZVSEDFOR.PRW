#Include 'parmtype.ch'
#Include "totvs.ch"

//-----------------------------------------------------------------------------
/*/{Protheus.doc} ZVSEDFOR
Validação Naturezas de Fornecedor x Natureza 
Natureza disponivel para fornecedor correspondente
X3_VLDUSER = IF(FindFunction("U_ZVSEDFOR"),U_ZVSEDFOR(),.T.)

@type  Function
@author Roberto Marques	
@since 18/01/2025
@history 11/12/2026, Joni, Chamado 001068: Tip Doc CAOA (E2_XTPSAP) pela natureza; o E2_XTNATUR nao passa pelo FA050Natur/FA050IMP
/*/

User Function ZVSEDFOR()
Local cCodFor   := M->E2_FORNECE
Local cLoja     := M->E2_LOJA
Local cCodNat   := M->E2_XTNATUR   
Local lRet      := .F.
Local cNatSA2   := ""
Local cNatZE1   := ""
Local lTrocou   := .F.

	SED->(dbSetOrder(1))
	If SED->(dbSeek(xFilial("SED") + cCodNat ))
        lRet := .T.
	Else
        FWAlertWarning("Natureza não Cadastrada", "MT103NAT")
        lRet := .F.
    Endif

        // Coso a chamada seja feita pelo Inbound não deve seguir com a validação
    If IsInCallStack("U_XCADP19") .or. IsInCallStack("U_XCADP20")
        Return .T.
    Endif

    cNatSA2 := Posicione("SA2",1,xFilial("SA2") + cCodFor + cLoja,"A2_NATUREZ" )

    ZE1->(dbSetOrder(1))
    If ZE1->(dbSeek(xFilial("ZE1") + cCodFor + cLoja ))
        cNatZE1 := ZE1->ZE1_NATURE
    Endif

    IF lRet // Encontrou natureza SED mas nao na ZE1 e nem na SA2
        IF !(Alltrim(cCodNat) $ (cNatSA2+"|"+cNatZE1))
            Help(" ",,"MT103NAT",,"Natureza "+cCodNat+" não permitida para este Fornecedor "+cCodFor+".",1,0,,,,,, {"Naturezas válidas: "+cNatZE1+" ou "+cNatSA2+"."})
            lRet := .F.
        EndIf
    EndIf    
    
    if lRet 
        lTrocou       := !(Alltrim(M->E2_NATUREZ) == Alltrim(M->E2_XTNATUR)) //Chamado 001068
        M->E2_NATUREZ := M->E2_XTNATUR
        If FindFunction("U_TpDocNat") //Chamado 001068
            U_TpDocNat(lTrocou)
        EndIf
    Endif

   
Return (lRet)
