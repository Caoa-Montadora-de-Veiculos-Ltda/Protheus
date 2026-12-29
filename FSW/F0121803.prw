#include "TOTVS.CH"
//------------------------------------------------------------------
/*/{Protheus.doc} F0121803
            Estorno da Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Restaura Saldo PA + atualiza dados Repatriamento

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
User Function F0121803()
    Local lRet      as logical
    Local aSays     as array
    Local aButtons  as array
    Local lOk       as logical
    Local cMsgErr	as character
    Local cMsgSol   as character

    lRet            := .F.
    aSays           := {}
    aButtons        := {}
    lOk             := .F.
    cMsgErr	        := ""
    cMsgSol         := ""

    //Popula as linhas que serão mostradas na tela
    aAdd(aSays, "Esta ação tem como objetivo realizar o Estorno da Compensação do Repatriamento")
    aAdd(aSays, "Prosseguir?")
    
    //Botões da tela, cada botão tem um Bloco de Código
    aAdd(aButtons, { 1, .T., {|| lOk := .T., FechaBatch() }} )
    aAdd(aButtons, { 2, .T., {|| lOk := .F., FechaBatch() }} )

    //Chama a tela principal
    FormBatch("Estornar Compesação Repatriamento", aSays, aButtons)

    //Se foi confirmado a tela
    If lOk
        FWMsgRun(,{ ||lRet := AchaCmp( @cMsgErr   ,@cMsgSol ) }    ,"Analisando dados", "Aguarde...")   
    Else
        cMsgErr	:=  "Ação abortada pelo operador"
        cMsgSol :=  ""
    Endif

    if !lRet

        Help(   NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                "Atenção"   ,;      //Código do Help no sigahlp, caso não for informado, deve-se informar o cMensagem
                NIL         ,;      //Caso informado, substitui o cCampo(Usado para o cMensagem)
                cMsgErr     ,;      //Mensagem apresentada pelo help quando o código não é informado
                1           ,;      //Linha inicial para apresentar a mensagem
                0           ,;      //Coluna inicial para apresentar a mensagem
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                NIL         ,;      //Mantido por compatibilidade, não utilizar
                .f.         ,;      //Indica se deve gravar log da mensagem de Help
                {cMsgSol} 	 ;      //Array simples com mensagem de solução para o Help
            )

    Endif

Return(Nil)
//------------------------------------------------------------------
/*/{Protheus.doc} F0121803
            Estorno da Compensação de Repatriamento
            EIC06-ID01218-Repatriamento

            Restaura Saldo PA + atualiza dados Repatriamento

@author     Alexandre Caetano
@since      06/10/2026
@version    12.1.2510
@type       User function
/*/
//-------------------------------------------------------------------
Static Function AchaCmp(cMsgErr     as character    ,;
                        cMsgSol     as character     ;
                        )
    Local lRet          as logical
    Local cAliasCmp     as character

    lRet                := .F.
    cAliasCmp           := GetNextAlias()

    BeginSQL Alias cAliasCmp

        SELECT  P56.R_E_C_N_O_ AS RECP56

        FROM    %table:P56%     P56

        WHERE   P56_FILIAL      =   %xfilial:P56%
            AND P56_WBHAWB      =   %exp:TRB->WB_HAWB%
            AND P56_WBEVEN      =   %exp:TRB->WB_EVENT%
            AND P56_WBPARC      =   %exp:TRB->WB_PARCELA%            
            AND P56_DATCOM      <>  ''
            AND P56.%notdel%
            
    EndSQL

    if (cAliasCmp)->( !EoF() )

        If AP100ElSdo( "TRB" )

            lRet        := .T.
            aF01218C    := U_F01218G1()

            aAdd(aF01218C    ,5                     )
            aAdd(aF01218C    ,(cAliasCmp)->RECP56   )
            aAdd(aF01218C    ,TRB->WB_HAWB          )
            aAdd(aF01218C    ,TRB->WB_EVENT         )
            aAdd(aF01218C    ,TRB->WB_PARCELA       )

        Else
           
            cMsgErr	:=  "Estorno da Compensação não realizada"                                                  + CRLF  + CRLF +;                       
                        "Ação abortada pelo operador"           

            cMsgSol := "Na rotina de Estorno da Compensação Repatriamento"                                      + CRLF  + CRLF +;
                       "Confirme a Restauração de Saldo da parcela" 

        Endif

    Else

        cMsgErr	:=  "Nenhuma Compensação de Repatriamento encontrada para esta parcela"
        cMsgSol :=  "Selecione um processo de Câmbio e parcela válida "

    Endif

    (cAliasCmp)->( dbCloseArea() )

Return(lRet)
