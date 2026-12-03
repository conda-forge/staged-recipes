"""Original MIT test of the installed Python adapter, using real MCP stdio.

Synthetic parameters only. No provider key, enabled execution or data request.
Prepared with AI assistance. Does not mock the client or server.
"""
import asyncio
import json
import os
from pathlib import Path
import shutil
import sys
from urllib.parse import parse_qs, urlsplit

from mcp import ClientSession, StdioServerParameters, stdio_client
import socialmediascraper_mcp.server as installed

checks = 0


def check(condition, message):
    global checks
    if not condition:
        raise AssertionError(message)
    checks += 1


def data(result):
    if result.structured_content is not None:
        return result.structured_content
    return json.loads(next(x.text for x in result.content if x.type == "text"))


async def main():
    check(Path(installed.__file__).resolve().is_relative_to(Path(sys.prefix).resolve()),
          "Import must come from the isolated installed environment")
    executable = shutil.which("socialmediascraper-mcp")
    check(executable is not None, "Installed console entry point exists")
    env = dict(os.environ)
    env.pop("SOCIALMEDIASCRAPER_API_KEY", None)
    env["SOCIALMEDIASCRAPER_ENABLE_PAID_REQUESTS"] = "false"
    env["SOCIALMEDIASCRAPER_PROCESS_BUDGET_USD"] = "0"
    params = StdioServerParameters(command=executable, env=env)
    async with stdio_client(params) as (read, write):
        async with ClientSession(read, write) as session:
            hello = await session.initialize()
            check(hello.server_info.version == "0.1.1", "Real packaged server handshake")
            tools = await session.list_tools()
            check({x.name for x in tools.tools} == {
                "list_operations", "describe_operation", "preview_request", "execute_request"
            }, "Four actual Python tools, distinct from Node tool names")
            catalog = data(await session.call_tool("list_operations", {"limit": 1}))
            check(catalog["total"] == 197, "Dated packaged catalog has 197 operations")
            op = data(await session.call_tool("describe_operation", {"operation_id": "tiktok_profile"}))
            check(op["operationId"] == "tiktok_profile", "Original operation schema returned")
            args = {"operation_id": "tiktok_profile", "parameters": {"handle": "synthetic_conda"},
                    "idempotency_key": "conda-synthetic-preview"}
            plan = data(await session.call_tool("preview_request", args))
            check(parse_qs(urlsplit(plan["url"]).query)["handle"] == ["synthetic_conda"],
                  "Synthetic parameter survives request planning")
            check(plan["idempotency_key"] == args["idempotency_key"], "Idempotency key retained")
            check(bool(plan["price_version"]) and "estimated_usd" in plan, "Dated cost estimate retained")
            unknown = await session.call_tool("describe_operation", {"operation_id": "synthetic_unknown"})
            check(unknown.is_error is True, "Unknown operation rejected")
            invalid = await session.call_tool("preview_request", {
                **args, "parameters": {"handle": "synthetic_conda", "unexpected": True}
            })
            check(invalid.is_error is True, "Unexpected operation field rejected")
            disabled = await session.call_tool("execute_request", {
                **args, "confirmed_estimated_usd": plan["estimated_usd"],
                "confirmed_price_version": plan["price_version"], "confirm_paid_request": True
            })
            check(disabled.is_error is True and any(
                "disabled" in getattr(x, "text", "").lower() for x in disabled.content
            ), "Execution rejects while disabled, before provider HTTP")
    print(f"CONDA_MCP_STDIO_OK checks={checks} python={sys.version.split()[0]} providerKeys=0 paidCalls=0")


if __name__ == "__main__":
    asyncio.run(asyncio.wait_for(main(), timeout=60))
