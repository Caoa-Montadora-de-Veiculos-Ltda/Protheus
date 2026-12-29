#include "totvs.ch"
#include "topconn.ch"

/*/{Protheus.doc} FINALEG
    O ponto de entrada FINALEG será executado na finalização do processo financeiro,
    permitindo a customização das regras de validação e processamento final.
@type function
@version 2.0
@author Wanderley Silva
@since 20/03/2025
@history 27/01/2026 ,Plinio Ribeiro ,Legenda Rastreabilidade do Reembolso (GAP516)
@history 11/12/2026 ,Joni ,Chamado 001068: PA sem alçada (E2_XSTAPRO em branco) e sem movimento bancário também recebe a legenda "Caoa - Sem movimento bancario"
@return _lRet, retorno lógico indicando sucesso ou falha na execução
*/ 
User Function FINALeg()
 
Local nReg      := PARAMIXB[1] // Com valor: Abrir a telinha de legendas ### Sem valor: Retornar as regras
Local cAlias    := PARAMIXB[2] // SE1 ou SE2
Local aRegras   := PARAMIXB[3] // Regras do padrão
Local aLegendas := PARAMIXB[4] // Legendas do padrão
Local aRet := {}
Local nI := 0
Local lAPROV := SuperGetMv("COA_WFAPRV",,.T.)
/*
    Sem Recno --> Retornar array com as regras para o Browse colocar as cores nas colunas.
    Com Recno --> Chamada quando acionado botão Legendas do browse -> Abrir telinha de Legendas (BrwLegenda)
*/
If nReg = Nil

    If lAPROV

        If cAlias == "SE1"

            // Exemplo: adicionar uma regra de legenda "mais prioritária" que as do padrão

            aAdd(aRet,{"E1_XSTAPRO=='P'","PMSEDT2"})
            aAdd(aRet,{"E1_XSTAPRO=='R'","BR_CANCEL"})

        ElseIf cAlias == "SE2"
            
        //  PCCRFO - 20/08/2026 - Removido (Chamado 000807)
        //  StartJob("U_fStatusPA()",getenvserver(),.F.,cEmpAnt,cFilAnt,"FINALEG")//Atualiza os status de PA em segundo plano
        //  Sleep(3000)//3 segundos
        
            aAdd(aRet,{"E2_XSTAPRO == 'P'   .and. Empty(E2_BAIXA)"                      ,"PMSEDT2"}) //Titulo aguardando liberação
            aAdd(aRet,{"Empty(E2_BAIXA) .and. E2_XSTAPRO <> 'R' .and. E2_XBLOCKP == 'W'","PMSEDT2"}) //Titulo com movimentacoes bloqueadas aguardando liberação
        //  aAdd(aRet,{"E2_TIPO    == 'PA ' .and. E2_XSTAPRO == 'B'"                    ,"PMSEDT4"}) //PA gerado pelo Ped. compras, e sem dados bancarios.           
            aAdd(aRet,{"(E2_XSTAPRO == 'A' .or. Empty(E2_XSTAPRO)) .and. E2_TIPO == 'PA ' .and. !U_VldMovPa()","PMSEDT4"}) //PA gerado pelo Ped. compras, e sem dados bancarios. Chamado 001068: tambem sem alcada (E2_XSTAPRO em branco)           
            aAdd(aRet,{"E2_XSTAPRO == 'R'"                                              ,"BR_CANCEL"})
        
        EndIf
    EndIf
 
    //Regras do padrão para retorno
    
    For nI := 1 To Len(aRegras)
        aAdd(aRet,{aRegras[nI][1],aRegras[nI][2]})
    Next nI

Else // Abrir telinha de Legendas (BrwLegenda)
 
    If !VerificaLegenda(aLegendas, "PMSEDT2")
        aAdd(aLegendas, {"PMSEDT2"  ,"Caoa - Titulo Aguardando Liberação"})
    EndIf
    If !VerificaLegenda(aLegendas, "PMSEDT4")
        aAdd(aLegendas, {"PMSEDT4"  ,"Caoa - Sem movimento bancario"})
    EndIf
    If !VerificaLegenda(aLegendas, "BR_CANCEL")
        aAdd(aLegendas, {"BR_CANCEL","Caoa - Titulo Recusado pelo Aprovador"})
    EndIf
 
    //PCCRFO - 27/01/2026 - Legenda Rastreabilidade do Reembolso (GAP516)
    If FWIsInCallStack("U_F0251620") .Or. FWIsInCallStack("U_F0251630")
        aRet := aLegendas
    Else
        BrwLegenda(cCadastro, "Legenda", aLegendas)
    EndIf
    
Endif
 
Return(aRet)

// Função para verificar se a legenda já existe
Static Function VerificaLegenda(aLegendas, cLegenda)

    Local nI := 0
    Local lExiste := .F.

    For nI := 1 To Len(aLegendas)
        If aLegendas[nI][1] == cLegenda
            lExiste := .T.
            Exit
        EndIf
    Next nI

Return lExiste

/*/{Protheus.doc} fStatusPA

-- Esta function é chamada via thread para não barrar a abertura da tela    
-- Atualiza o status de movimentos bancarios de titulos do tipo PA.
-- Verifica os ultimos 180 dias.

@type function
@version 2.0
@author Gilvan Reis
@since 18/12/2025
@history 20/08/2026 ,Plinio Ribeiro ,Removido (Chamado 000807)
@return nil
*/ 
/*
User Function fStatusPA(cEmpOrig,cFilAtual,cOrig,nReg)

    Local cAliasPA := GetNextAlias()

    IF Alltrim(cOrig) == "FA050FIN" //Inclusao de titulo manual
        
        If !SE5->(DbSeek(SE2->E2_FILIAL+SE2->E2_PREFIXO+SE2->E2_NUM+SE2->E2_PARCELA+SE2->E2_TIPO+SE2->E2_FORNECE+SE2->E2_LOJA))
            //Sem mov. bancario
            TCSqlExec("UPDATE "+ RETSQLNAME("SE2") +" SET E2_XSTAPRO = 'B' WHERE R_E_C_N_O_ = "+ AllTrim(Str(nReg)))
        Else
            //Com mov. bancario
            TCSqlExec("UPDATE "+ RETSQLNAME("SE2") +" SET E2_XSTAPRO = 'A' WHERE R_E_C_N_O_ = "+ AllTrim(Str(nReg)))
        Endif
        
    Else

        RpcClearEnv()
        RpcSetEnv(cEmpOrig, cFilAtual)

        cProces := '%' + " E2_EMISSAO BETWEEN '"+Dtos(Date()-180)+"' AND '"+Dtos(Date())+"' "+ '%'
    
        BeginSQL alias cAliasPA

            SELECT E2_FILIAL,
                E2_PREFIXO,
                E2_NUM,
                E2_PARCELA,
                E2_TIPO,
                E2_FORNECE,
                E2_LOJA,
                R_E_C_N_O_

            FROM %Table:SE2% SE2          

            WHERE SE2.%NotDel%
            AND E2_FILIAL  =  %Exp:xFilial("SE2")% 
            AND %Exp:cProces%        
            AND E2_TIPO = "PA"
            AND E2_XSTAPRO NOT IN ('P','R') 
            AND E2_ORIGEM <> 'SIGAEIC'         
            
        EndSQL

        (cAliasPA)->(DbGoTop())
        SE5->(DbSetOrder(7))

        While (cAliasPA)->(!EOF())
    
            If !SE5->(DbSeek((cAliasPA)->E2_FILIAL+(cAliasPA)->E2_PREFIXO+(cAliasPA)->E2_NUM+(cAliasPA)->E2_PARCELA+(cAliasPA)->E2_TIPO+(cAliasPA)->E2_FORNECE+(cAliasPA)->E2_LOJA))
                //Sem mov. bancario
                TCSqlExec("UPDATE "+ RETSQLNAME("SE2") +" SET E2_XSTAPRO = 'B' WHERE R_E_C_N_O_ = "+ AllTrim(Str((cAliasPA)->R_E_C_N_O_)))
            Else
                //Com mov. bancario
                TCSqlExec("UPDATE "+ RETSQLNAME("SE2") +" SET E2_XSTAPRO = 'A' WHERE R_E_C_N_O_ = "+ AllTrim(Str((cAliasPA)->R_E_C_N_O_)))
            Endif

            (cAliasPA)->(dbSkip())

        EndDo

        (cAliasPA)->(DbCloseArea())

        RpcClearEnv()

    Endif

Return
*/


/*/{Protheus.doc} VldMovPa
Verifica se o Titulo possui movimentacao bancaria - Chamado 000807
@type function
@author Plinio Ribeiro
@since  20/08/2026
@return lRet    ,Logical    ,TRUE / FALSE
*/ 
User Function VldMovPa()

	Local lRet  As Logical

    SE5->(DbSetOrder(7)) //E5_FILIAL+E5_PREFIXO+E5_NUMERO+E5_PARCELA+E5_TIPO+E5_CLIFOR+E5_LOJA+E5_SEQ

    lRet := SE5->(DbSeek(SE2->(E2_FILIAL+E2_PREFIXO+E2_NUM+E2_PARCELA+E2_TIPO+E2_FORNECE+E2_LOJA)))

Return lRet
