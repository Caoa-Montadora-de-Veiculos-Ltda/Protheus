#INCLUDE "PROTHEUS.CH"

/*/{Protheus.doc} F0136310
    somar o valor total com impostos do Pedido de Compras - ID 363
    @type  Function
    @author user
    Edson Bella
    @since 21/11/2025
    User 
    @param param_name, param_type, param_descr
    return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/

User Function F0136310(cTotal)
    Local aArea    	:= FWGetArea()
    Local nValor    := 0
    Local aAreaSC7 	:= SC7->(FwGetArea())
    Local cNumCtr
    Local nItem     := 0
    Local aCampos
    Local cCampoAtu
    Local nCampoAtu
    Local cValidAtu
    Local nIndice   := 1
    Local aValids   := {}
    Local cEstado   := SuperGetMV("FS_C36310A",.F.,"GO")
    Local nDentro   := SuperGetMV("FS_C36310B",.F.,0.8440) 
    Local nFora     := SuperGetMV("FS_C36310C",.F.,0.8375)

    DBSelectArea("SC7") 
    dbSetOrder(25)

    If dbSeek(xFilial("SC7")+CN9->CN9_NUMERO+CN9->CN9_REVISA) 

        cNumCtr:=CN9->CN9_NUMERO+CN9->CN9_REVISA
        
        If cTotal == "1" //Valor total dos impostos + Net
            nIndice:= If (Posicione("SA2",1,xFilial("SA2")+SC7->C7_FORNECE+SC7->C7_LOJA,"A2_EST")==cEstado, nDentro, nFora)
        EndIf
        //Busca todos os campos da SC7 e em seguida, todos os valids, que tenham "MAFISREF"
        aCampos := SC7->(DbStruct())
        For nCampoAtu := 1 To Len(aCampos)
            cCampoAtu := aCampos[nCampoAtu][1]
            cValidAtu := Alltrim(Upper( GetSX3Cache(cCampoAtu, "X3_VALID") ))
            //Se tiver o MAFISREF na validação, vamos adicionar num segundo array
            If "MAFISREF" $ cValidAtu
                aAdd(aValids, {cCampoAtu, cValidAtu})
            EndIf
        Next
    
        //Encerra o cálculo fiscal caso tenha algum em memória
        MaFisEnd()
    
        //Inicializa o cálculo fiscal
        MaFisIni(SC7->C7_FORNECE, SC7->C7_LOJA, "F", "N", "R", {})
    
        //Agora percorre todos os itens do pedido de compras
        While ! SC7->(EoF()) .And. SC7->C7_FILIAL + SC7->C7_CONTRA + SC7->C7_CONTREV == FWxFilial("SC7") + cNumCtr
    
            //Inicia o carregamento do item do pedido
            nItem++
            MaFisIniLoad(nItem)
            //Percorre os valids de campo
            For nCampoAtu := 1 To Len(aValids)
                cCampoAtu := aValids[nCampoAtu][1]
                cValidAtu := aValids[nCampoAtu][2]
                //Busca as posições inicias e finais dentro do MAFISREF
                nPosInici  := At('MAFISREF("', cValidAtu) + 10
                nPosFinal  := At('","MT120",', cValidAtu)
                //Pega apenas o conteúdo entre a posição inicial e final
                cReferenc := SubStr(cValidAtu, nPosInici, nPosFinal - nPosInici)
                //Carrega a informação da SC7 para o cálculo fiscal
                MaFisLoad(cReferenc, &("SC7->"+ cCampoAtu), nItem)
            Next
            //Encerra o carregamento do item do pedido
            MaFisEndLoad(nItem, 2)
            SC7->(DbSkip())
        EndDo
    
        nValor := MaFisRet(,"NF_TOTAL") / nIndice

    EndIf

    //Encerra o cálculo fiscal
    MaFisEnd()

    FwRestarea(aArea)
    FwRestarea(aAreaSC7)

Return nValor
