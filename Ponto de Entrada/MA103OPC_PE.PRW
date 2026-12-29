/* =====================================================================================
Programa.: MA103OPC
Autor....: CAOA - Valter Carvalho
Data.....: 15/11/2021
Descricao / Objetivo: Cria um menu na tela de dpcumento de entrada para classificar notas fiscais filhas.
Doc. Origem:
Solicitante: CAOA - Montadora - Anápolis
Uso......:
=====================================================================================
 */
User Function MA103OPC()
Local _aRes := {}
Local _cGrpMot  := AllTrim(SuperGetMV("CMP_GRPMOT",,"2010022001"))
Local _cGrpPec  := AllTrim(SuperGetMV("CMP_GRPPEC",,"2010033001"))

     //If ( AllTrim(FwCodEmp()) == "2010" .And. AllTrim(FwFilial()) == "2001" ) //Empresa Anapolis
	If ( AllTrim(FWCodFil()) $ _cGrpMot ) //ANAPOLIS  GAP474	
          _aRes        :={{"Caoa - Classf/desbloquer NF EIC" , "U_ZEICF018( 'MAE' )" , 0 , 3}}
     //ElseIf ( ( AllTrim(FwCodEmp()) == "2020" .And. AllTrim(FwFilial()) == "2001" ) .Or. ( AllTrim(FwCodEmp()) == "9010" .And. AllTrim(FwFilial()) == "HAD1" ) ) //Empresa 02-Franco da Rocha | 90- HMB
	ElseIf ( AllTrim(FWCodFil()) $ _cGrpPec ) //FRANCO DA ROCHA GAP474
          _aRes       :={{"Caoa - Classf/desbloquer NF EIC" , "U_ZEICF018( 'MAE' )" , 0 , 3},;
                         {"Caoa - Integrar NFiscal RgLog"   , "U_ZWSR010(SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_FORNECE,SF1->F1_LOJA, .T.)", 0, 3 },;
                         {"Caoa - Verif.Integração RgLog"   , "U_ZCOMF047(SF1->F1_DOC,SF1->F1_SERIE,SF1->F1_TIPO,SF1->F1_FORNECE,SF1->F1_LOJA,.T.)", 0, 3 } }
     EndIf

     AjX7OprTes() // Corrige se necessário o gatilho padrão do campo C7_OPER
Return(_aRes)

//-----------------------------------------------------------------------------
/*/{Protheus.doc} AjX7OprTes
    Esta função percorre a tabela SX7 e identifica registros do campo D1_OPER 
    cujo contradomínio (X7_CDOMIN) é igual a "D1_TES" 
    e cuja regra (X7_REGRA) contenha a string "MaTesInt". 
    Ao encontrar, substitui a regra pelo conteúdo da função "U_ZFATF042()".

@type  static function
@author Wanderley M Silva
@since  26/06/2025
@version 1.0
@return lAchou, lógico indicando se houve ou não alteração
@example
    AjX7OprTes()
/*/
//-----------------------------------------------------------------------------
Static Function AjX7OprTes()
    Local aArea     := GetArea()
    Local lAchou    := .F.

    SX7->(dbSetOrder(1)) // Ordem por X7_CAMPO

    If SX7->(DbSeek("D1_OPER"))
        While !SX7->(Eof()) .And. AllTrim(SX7->X7_CAMPO) == "D1_OPER"
            If AllTrim(SX7->X7_CDOMIN) == "D1_TES" .And. ;
               "MaTesInt" $ SX7->X7_REGRA
               //"U_ZFAT" $ SX7->X7_REGRA

                RecLock("SX7", .F.)
                SX7->X7_REGRA := "U_ZFATF042()"
                //SX7->X7_REGRA := 'MaTesInt(1,M->D1_OPER,cA100For,cLoja,If(cTipo$"DB","C","F"),M->D1_COD,"D1_TES",,cUfOrig)'
                SX7->(MsUnlock())

                lAchou := .T.
            EndIf

            SX7->(DbSkip())
        EndDo
    EndIf

    RestArea(aArea)

Return(lAchou)